import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { DEFAULT_API_BASE_URL, normalizeBaseUrl } from '../common/AppConfig';
import { PositionRow, SummaryData, TxRow } from './Rows';
import { SessionStore } from '../service/SessionStore';
import { ApiClient } from '../service/ApiClient';

const TAG = 'FamilyWealth';
const DOMAIN = 0xF001;

@Observed
export class AppModel {
  /** boot | login | main */
  @Track phase: string = 'boot';
  @Track stamp: number = 0;
  @Track email: string = '';
  @Track baseUrl: string = DEFAULT_API_BASE_URL;
  @Track formError: string = '';
  @Track busy: boolean = false;

  @Track summaryError: string = '';
  @Track summaryLoaded: boolean = false;
  @Track currency: string = 'CNY';
  @Track netWorth: number | null = null;
  @Track dayPnl: number | null = null;
  @Track dayPct: number | null = null;
  @Track investable: number | null = null;
  @Track totalAssets: number | null = null;
  @Track liabilities: number | null = null;
  @Track cashLiquidity: number | null = null;
  @Track inTransitTotal: number | null = null;
  @Track inTransitPurchase: number | null = null;
  @Track inTransitRedemption: number | null = null;
  @Track updatedAt: string = '';
  @Track ledgerNote: string = '';
  @Track positions: PositionRow[] = [];
  @Track droppedPositions: number = 0;

  @Track txError: string = '';
  @Track txLoaded: boolean = false;
  @Track txBusy: boolean = false;
  @Track transactions: TxRow[] = [];
  @Track txHasMore: boolean = false;
  @Track txDropped: number = 0;

  private context: common.Context | null = null;
  private token: string = '';
  private summaryGen: number = 0;
  private txGen: number = 0;
  private txCursor: string = '';

  private notify(): void {
    this.stamp = this.stamp + 1;
  }

  async bootstrap(context: common.Context): Promise<void> {
    this.context = context;
    try {
      const stored = await SessionStore.load(context);
      const base = normalizeBaseUrl(stored.baseUrl);
      this.baseUrl = base === null ? DEFAULT_API_BASE_URL : base;
      this.token = stored.token;
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'read session failed: %{public}s', JSON.stringify(error));
      this.formError = '无法读取本机登录状态';
      this.phase = 'login';
      this.notify();
      return;
    }
    if (this.token.length === 0) {
      this.phase = 'login';
      this.notify();
      return;
    }
    await this.loadSummary();
    if (this.phase === 'login') {
      return;
    }
    this.phase = 'main';
    this.notify();
    this.loadTransactions(true);
  }

  async commitBaseUrl(input: string): Promise<void> {
    const trimmed = input.trim();
    if (trimmed.length === 0) {
      this.baseUrl = DEFAULT_API_BASE_URL;
    } else {
      const normalized = normalizeBaseUrl(trimmed);
      if (normalized === null) {
        this.formError = '服务器地址需要以 http:// 或 https:// 开头，且不能包含账号密码';
        this.notify();
        return;
      }
      this.baseUrl = normalized;
    }
    this.formError = '';
    this.notify();
    if (this.context !== null) {
      await SessionStore.saveBaseUrl(this.context, this.baseUrl);
    }
  }

  async login(email: string, password: string): Promise<void> {
    if (this.busy) {
      return;
    }
    const normalized = normalizeBaseUrl(this.baseUrl);
    if (normalized === null) {
      this.formError = '服务器地址需要以 http:// 或 https:// 开头，且不能包含账号密码';
      this.notify();
      return;
    }
    this.baseUrl = normalized;
    const account = email.trim();
    if (account.length === 0 || password.length === 0) {
      this.formError = '请输入邮箱和密码';
      this.notify();
      return;
    }
    this.email = account;
    this.busy = true;
    this.formError = '';
    this.notify();
    const result = await ApiClient.login(this.baseUrl, account, password);
    this.busy = false;
    if (result.token.length === 0) {
      this.formError = result.message.length > 0 ? result.message : '登录失败';
      this.notify();
      return;
    }
    this.token = result.token;
    if (this.context !== null) {
      try {
        await SessionStore.saveBaseUrl(this.context, this.baseUrl);
        await SessionStore.saveToken(this.context, result.token);
      } catch (error) {
        hilog.error(DOMAIN, TAG, 'save session failed: %{public}s', JSON.stringify(error));
      }
    }
    this.phase = 'main';
    this.summaryLoaded = false;
    this.txLoaded = false;
    this.notify();
    await this.loadSummary();
    if (this.phase !== 'main') {
      return;
    }
    this.loadTransactions(true);
  }

  async logout(): Promise<void> {
    const token = this.token;
    const base = this.baseUrl;
    await this.clearLocalSession();
    this.phase = 'login';
    this.formError = '';
    this.notify();
    if (token.length > 0) {
      ApiClient.logout(base, token);
    }
  }

  async loadSummary(): Promise<void> {
    if (this.token.length === 0) {
      return;
    }
    const gen = ++this.summaryGen;
    this.summaryError = '';
    this.notify();
    const result = await ApiClient.fetchSummary(this.baseUrl, this.token);
    if (gen !== this.summaryGen) {
      return;
    }
    if (result.unauthorized) {
      await this.expireSession(result.message);
      return;
    }
    if (result.data === null) {
      this.summaryLoaded = false;
      this.summaryError = result.message.length > 0 ? result.message : '总览加载失败';
      this.notify();
      return;
    }
    this.applySummary(result.data);
    this.notify();
  }

  async loadTransactions(reset: boolean): Promise<void> {
    if (this.token.length === 0 || this.txBusy) {
      return;
    }
    const gen = reset ? ++this.txGen : this.txGen;
    const cursor = reset ? '' : this.txCursor;
    this.txBusy = true;
    if (reset) {
      this.txError = '';
    }
    this.notify();
    const result = await ApiClient.fetchTransactions(this.baseUrl, this.token, cursor);
    this.txBusy = false;
    if (gen !== this.txGen) {
      this.notify();
      return;
    }
    if (result.unauthorized) {
      await this.expireSession(result.message);
      return;
    }
    if (result.page === null) {
      this.txError = result.message.length > 0 ? result.message : '流水加载失败';
      if (reset) {
        this.txLoaded = false;
      }
      this.notify();
      return;
    }
    if (reset) {
      this.transactions = result.page.rows;
      this.txDropped = result.page.dropped;
    } else {
      const next: TxRow[] = [];
      for (let index = 0; index < this.transactions.length; index++) {
        next.push(this.transactions[index]);
      }
      for (let index = 0; index < result.page.rows.length; index++) {
        next.push(result.page.rows[index]);
      }
      this.transactions = next;
      this.txDropped = this.txDropped + result.page.dropped;
    }
    this.txLoaded = true;
    this.txError = '';
    if (result.page.hasMore) {
      if (result.page.nextCursor.length === 0) {
        this.txHasMore = false;
        this.txCursor = '';
        this.txError = '还有更多流水，但服务器没有返回分页游标';
      } else {
        this.txHasMore = true;
        this.txCursor = result.page.nextCursor;
      }
    } else {
      this.txHasMore = false;
      this.txCursor = '';
    }
    this.notify();
  }

  private applySummary(data: SummaryData): void {
    this.summaryLoaded = true;
    this.summaryError = '';
    this.currency = data.currency;
    this.netWorth = data.netWorth;
    this.dayPnl = data.dayPnl;
    this.dayPct = data.dayPct;
    this.investable = data.investable;
    this.totalAssets = data.totalAssets;
    this.liabilities = data.liabilities;
    this.cashLiquidity = data.cashLiquidity;
    this.inTransitTotal = data.inTransitTotal;
    this.inTransitPurchase = data.inTransitPurchase;
    this.inTransitRedemption = data.inTransitRedemption;
    this.updatedAt = data.updatedAt;
    this.positions = data.positions;
    this.droppedPositions = data.droppedPositions;
    let note = '';
    if (data.ledgerTxCount !== null) {
      note = '账本记录 ' + data.ledgerTxCount.toString();
    }
    if (data.ledgerHash.length > 0) {
      note = note.length > 0 ? note + ' · 最近审计 ' + data.ledgerHash : '最近审计 ' + data.ledgerHash;
    }
    this.ledgerNote = note;
  }

  private async expireSession(message: string): Promise<void> {
    await this.clearLocalSession();
    this.formError = message.length > 0 ? message : '登录已失效，请重新登录';
    this.phase = 'login';
    this.notify();
  }

  private async clearLocalSession(): Promise<void> {
    this.token = '';
    this.summaryGen++;
    this.txGen++;
    this.summaryLoaded = false;
    this.summaryError = '';
    this.positions = [];
    this.droppedPositions = 0;
    this.netWorth = null;
    this.dayPnl = null;
    this.dayPct = null;
    this.investable = null;
    this.totalAssets = null;
    this.liabilities = null;
    this.cashLiquidity = null;
    this.inTransitTotal = null;
    this.inTransitPurchase = null;
    this.inTransitRedemption = null;
    this.updatedAt = '';
    this.ledgerNote = '';
    this.txLoaded = false;
    this.txBusy = false;
    this.txError = '';
    this.transactions = [];
    this.txHasMore = false;
    this.txCursor = '';
    this.txDropped = 0;
    if (this.context !== null) {
      try {
        await SessionStore.saveToken(this.context, '');
      } catch (error) {
        hilog.error(DOMAIN, TAG, 'clear session failed: %{public}s', JSON.stringify(error));
      }
    }
  }
}
