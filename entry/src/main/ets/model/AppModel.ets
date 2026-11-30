import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { util } from '@kit.ArkTS';
import { DEFAULT_API_BASE_URL, normalizeBaseUrl } from '../common/AppConfig';
import { beijingMonthKey } from '../common/Format';
import { TxDraftInput, buildTxBody, keepIdempotencyKey } from '../common/TxDraft';
import { AccountRow, LedgerAsset, PositionRow, SummaryData, TxRow } from './Rows';
import { AssetDetail, CalendarDay, IntradaySeries, MonthPnl, PerformanceData, QuoteRow, WealthPoint } from './Market';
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
  @Track delta30: number | null = null;
  @Track delta30Pct: number | null = null;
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
  @Track positionsError: string = '';
  @Track accounts: AccountRow[] = [];

  @Track txError: string = '';
  @Track txLoaded: boolean = false;
  @Track txBusy: boolean = false;
  @Track transactions: TxRow[] = [];
  @Track txHasMore: boolean = false;
  @Track txDropped: number = 0;

  @Track trendLoaded: boolean = false;
  @Track trendError: string = '';
  @Track trendLabel: string = '';
  @Track trend: WealthPoint[] = [];

  @Track detailOpen: boolean = false;
  @Track detailBusy: boolean = false;
  @Track detailError: string = '';
  @Track detailAssetId: string = '';
  @Track detail: AssetDetail | null = null;

  @Track recordOpen: boolean = false;
  @Track recordBusy: boolean = false;
  @Track recordOk: boolean = false;
  @Track recordMessage: string = '';
  @Track ledgerAssets: LedgerAsset[] = [];

  @Track watchLoaded: boolean = false;
  @Track watchBusy: boolean = false;
  @Track watchError: string = '';
  @Track quotes: QuoteRow[] = [];
  @Track quoteProvider: string = '';
  @Track intraday: IntradaySeries[] = [];
  @Track intradayError: string = '';
  @Track intradayAsOf: string = '';
  @Track performance: PerformanceData | null = null;
  @Track performanceError: string = '';
  @Track benchmark: string = 'sh000300';
  @Track calendarMonth: string = '';
  @Track calendarDays: CalendarDay[] = [];
  @Track calendarMonthPnl: number | null = null;
  @Track calendarDaysCount: number = 0;
  @Track calendarMonths: MonthPnl[] = [];
  @Track calendarError: string = '';

  private context: common.Context | null = null;
  private token: string = '';
  private summaryGen: number = 0;
  private txGen: number = 0;
  private txCursor: string = '';
  private trendGen: number = 0;
  private detailGen: number = 0;
  private watchGen: number = 0;
  private positionsFromApi: boolean = false;
  private summaryPositions: PositionRow[] = [];
  private summaryDropped: number = 0;
  private idemKey: string = '';
  private idemBody: string = '';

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
    this.loadPositions();
    this.loadTrend();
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
    this.positionsFromApi = false;
    this.watchLoaded = false;
    this.notify();
    await this.loadSummary();
    if (this.phase !== 'main') {
      return;
    }
    this.loadPositions();
    this.loadTrend();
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
    this.rebuildLedger();
    this.notify();
  }

  private applySummary(data: SummaryData): void {
    this.summaryLoaded = true;
    this.summaryError = '';
    this.currency = data.currency;
    this.netWorth = data.netWorth;
    this.dayPnl = data.dayPnl;
    this.dayPct = data.dayPct;
    this.delta30 = data.delta30;
    this.delta30Pct = data.delta30Pct;
    this.investable = data.investable;
    this.totalAssets = data.totalAssets;
    this.liabilities = data.liabilities;
    this.cashLiquidity = data.cashLiquidity;
    this.inTransitTotal = data.inTransitTotal;
    this.inTransitPurchase = data.inTransitPurchase;
    this.inTransitRedemption = data.inTransitRedemption;
    this.updatedAt = data.updatedAt;
    this.accounts = data.accounts;
    this.summaryPositions = data.positions;
    this.summaryDropped = data.droppedPositions;
    if (!this.positionsFromApi) {
      this.positions = data.positions;
      this.droppedPositions = data.droppedPositions;
    }
    this.rebuildLedger();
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
    this.trendGen++;
    this.detailGen++;
    this.watchGen++;
    this.summaryLoaded = false;
    this.summaryError = '';
    this.positions = [];
    this.summaryPositions = [];
    this.positionsFromApi = false;
    this.droppedPositions = 0;
    this.summaryDropped = 0;
    this.positionsError = '';
    this.accounts = [];
    this.ledgerAssets = [];
    this.netWorth = null;
    this.dayPnl = null;
    this.dayPct = null;
    this.delta30 = null;
    this.delta30Pct = null;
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
    this.trend = [];
    this.trendLoaded = false;
    this.trendError = '';
    this.trendLabel = '';
    this.detailOpen = false;
    this.detailBusy = false;
    this.detailError = '';
    this.detailAssetId = '';
    this.detail = null;
    this.recordOpen = false;
    this.recordBusy = false;
    this.recordOk = false;
    this.recordMessage = '';
    this.idemKey = '';
    this.idemBody = '';
    this.watchLoaded = false;
    this.watchBusy = false;
    this.watchError = '';
    this.quotes = [];
    this.quoteProvider = '';
    this.intraday = [];
    this.intradayError = '';
    this.intradayAsOf = '';
    this.performance = null;
    this.performanceError = '';
    this.calendarMonth = '';
    this.calendarDays = [];
    this.calendarMonthPnl = null;
    this.calendarDaysCount = 0;
    this.calendarMonths = [];
    this.calendarError = '';
    if (this.context !== null) {
      try {
        await SessionStore.saveToken(this.context, '');
      } catch (error) {
        hilog.error(DOMAIN, TAG, 'clear session failed: %{public}s', JSON.stringify(error));
      }
    }
  }

  async refreshHome(): Promise<void> {
    await this.loadSummary();
    if (this.phase !== 'main') {
      return;
    }
    await this.loadPositions();
    await this.loadTrend();
  }

  async loadPositions(): Promise<void> {
    if (this.token.length === 0) {
      return;
    }
    const result = await ApiClient.fetchPositions(this.baseUrl, this.token);
    if (result.unauthorized) {
      await this.expireSession(result.message);
      return;
    }
    if (result.message.length > 0 && result.rows.length === 0 && !this.positionsFromApi) {
      this.positionsError = result.message;
      this.positions = this.summaryPositions;
      this.droppedPositions = this.summaryDropped;
      this.rebuildLedger();
      this.notify();
      return;
    }
    if (result.message.length > 0) {
      this.positionsError = result.message;
      this.notify();
      return;
    }
    this.positions = result.rows;
    this.droppedPositions = result.dropped;
    this.positionsFromApi = true;
    this.positionsError = '';
    this.rebuildLedger();
    this.notify();
  }

  async loadTrend(): Promise<void> {
    if (this.token.length === 0) {
      return;
    }
    const gen = ++this.trendGen;
    const snapshots = await ApiClient.fetchSnapshotSeries(this.baseUrl, this.token);
    if (gen !== this.trendGen) {
      return;
    }
    if (snapshots.unauthorized) {
      await this.expireSession(snapshots.message);
      return;
    }
    if (snapshots.message.length === 0 && snapshots.points.length > 0) {
      this.trend = snapshots.points;
      this.trendLoaded = true;
      this.trendError = '';
      this.trendLabel = '最近快照';
      this.notify();
      return;
    }
    const monthly = await ApiClient.fetchMonthlyTrend(this.baseUrl, this.token);
    if (gen !== this.trendGen) {
      return;
    }
    if (monthly.unauthorized) {
      await this.expireSession(monthly.message);
      return;
    }
    const signaled = signaledWealth(monthly.points);
    if (monthly.message.length === 0 && signaled.length > 0) {
      this.trend = signaled;
      this.trendLoaded = true;
      this.trendError = '';
      this.trendLabel = '月度快照';
      this.notify();
      return;
    }
    this.trend = [];
    this.trendLoaded = true;
    this.trendLabel = '';
    if (snapshots.message.length > 0) {
      this.trendError = snapshots.message;
    } else if (monthly.message.length > 0) {
      this.trendError = monthly.message;
    } else {
      this.trendError = '';
    }
    this.notify();
  }

  openDetail(assetId: string): void {
    const id = assetId.trim();
    if (id.length === 0) {
      return;
    }
    this.recordOpen = false;
    this.detailOpen = true;
    this.detailAssetId = id;
    const current = this.detail;
    if (current === null || current.assetId !== id) {
      this.detail = null;
    }
    this.detailError = '';
    this.notify();
    this.loadDetail();
  }

  closeDetail(): void {
    this.detailGen++;
    this.detailOpen = false;
    this.detailBusy = false;
    this.notify();
  }

  async loadDetail(): Promise<void> {
    if (this.token.length === 0 || this.detailAssetId.length === 0) {
      return;
    }
    const gen = ++this.detailGen;
    const assetId = this.detailAssetId;
    this.detailBusy = true;
    this.detailError = '';
    this.notify();
    const detailResult = await ApiClient.fetchAssetDetail(this.baseUrl, this.token, assetId);
    if (gen !== this.detailGen) {
      return;
    }
    if (detailResult.unauthorized) {
      await this.expireSession(detailResult.message);
      return;
    }
    if (detailResult.detail === null) {
      this.detailBusy = false;
      this.detail = null;
      this.detailError = detailResult.message.length > 0 ? detailResult.message : '资产详情加载失败';
      this.notify();
      return;
    }
    const detail = detailResult.detail;
    const symbol = detail.symbol;
    if (symbol.length > 0) {
      const symbols: string[] = [symbol];
      const prices = await ApiClient.fetchPrices(this.baseUrl, this.token, symbols);
      const intraday = await ApiClient.fetchIntraday(this.baseUrl, this.token, symbols);
      if (gen !== this.detailGen) {
        return;
      }
      if (prices.unauthorized || intraday.unauthorized) {
        await this.expireSession(prices.unauthorized ? prices.message : intraday.message);
        return;
      }
      detail.liveError = prices.message;
      if (prices.quotes.length > 0) {
        detail.liveQuote = prices.quotes[0];
      }
      detail.intradayError = intraday.message;
      if (intraday.series.length > 0) {
        detail.intraday = intraday.series[0];
      }
    }
    this.detail = detail;
    this.detailBusy = false;
    this.detailError = '';
    this.notify();
  }

  openRecord(): void {
    this.detailOpen = false;
    this.detailGen++;
    this.recordOpen = true;
    this.recordOk = false;
    this.recordMessage = '';
    this.notify();
    this.harvestAssets();
  }

  closeRecord(): void {
    this.recordOpen = false;
    this.recordBusy = false;
    this.notify();
  }

  touchRecord(): void {
    if (this.recordOk) {
      this.recordOk = false;
      this.recordMessage = '';
      this.notify();
    }
  }

  async harvestAssets(): Promise<void> {
    if (this.token.length === 0) {
      return;
    }
    const result = await ApiClient.fetchTransactionPage(this.baseUrl, this.token, '', 200);
    if (result.unauthorized) {
      await this.expireSession(result.message);
      return;
    }
    if (result.page !== null) {
      this.mergeAssetsFromTransactions(result.page.rows);
      this.notify();
    }
  }

  async submitRecord(input: TxDraftInput): Promise<void> {
    if (this.recordBusy || this.token.length === 0) {
      return;
    }
    const built = buildTxBody(input);
    if (built.error.length > 0) {
      this.recordOk = false;
      this.recordMessage = built.error;
      this.notify();
      return;
    }
    if (!keepIdempotencyKey(this.idemKey, this.idemBody, built.body)) {
      this.idemKey = util.generateRandomUUID(true);
      this.idemBody = built.body;
    }
    this.recordBusy = true;
    this.recordOk = false;
    this.recordMessage = '';
    this.notify();
    const result = await ApiClient.postTransaction(this.baseUrl, this.token, built.body, this.idemKey);
    this.recordBusy = false;
    if (result.unauthorized) {
      await this.expireSession(result.message);
      return;
    }
    if (!result.ok) {
      if (result.conflict) {
        this.idemKey = '';
        this.idemBody = '';
      }
      this.recordOk = false;
      this.recordMessage = result.message.length > 0 ? result.message : '记账失败';
      this.notify();
      return;
    }
    this.idemKey = '';
    this.idemBody = '';
    this.recordOk = true;
    let message = result.replayed ? '这笔提交已在账本中，重复提交已自动忽略' : '已写入账本';
    if (result.warning.length > 0) {
      message = message + '；' + result.warning;
    }
    this.recordMessage = message;
    this.notify();
    this.loadSummary();
    this.loadPositions();
    this.loadTrend();
    this.loadTransactions(true);
  }

  async loadWatch(): Promise<void> {
    if (this.token.length === 0 || this.watchBusy) {
      return;
    }
    const gen = ++this.watchGen;
    this.watchBusy = true;
    this.watchError = '';
    this.notify();
    const symbols = this.quoteSymbols();
    const prices = await ApiClient.fetchPrices(this.baseUrl, this.token, symbols);
    if (gen !== this.watchGen) {
      return;
    }
    if (prices.unauthorized) {
      await this.expireSession(prices.message);
      return;
    }
    const intradaySymbols: string[] = ['all'];
    const intraday = await ApiClient.fetchIntraday(this.baseUrl, this.token, intradaySymbols);
    if (gen !== this.watchGen) {
      return;
    }
    if (intraday.unauthorized) {
      await this.expireSession(intraday.message);
      return;
    }
    this.quotes = prices.quotes;
    this.quoteProvider = prices.provider;
    this.intraday = intraday.series;
    this.intradayAsOf = intraday.asOf;
    this.intradayError = intraday.message;
    if (prices.message.length > 0 && prices.quotes.length === 0) {
      this.watchError = prices.message;
    } else {
      this.watchError = '';
    }
    this.watchLoaded = true;
    this.watchBusy = false;
    this.notify();
    if (this.calendarMonth.length === 0) {
      this.calendarMonth = beijingMonthKey(Date.now());
    }
    await this.loadPerformance();
    if (gen !== this.watchGen) {
      return;
    }
    await this.loadCalendar(this.calendarMonth);
  }

  async loadPerformance(): Promise<void> {
    if (this.token.length === 0) {
      return;
    }
    const gen = this.watchGen;
    const result = await ApiClient.fetchPerformance(this.baseUrl, this.token, this.benchmark);
    if (gen !== this.watchGen) {
      return;
    }
    if (result.unauthorized) {
      await this.expireSession(result.message);
      return;
    }
    if (result.data === null) {
      this.performance = null;
      this.performanceError = result.message.length > 0 ? result.message : '区间收益加载失败';
    } else {
      this.performance = result.data;
      this.performanceError = '';
    }
    this.notify();
  }

  async setBenchmark(symbol: string): Promise<void> {
    if (symbol === this.benchmark) {
      return;
    }
    this.benchmark = symbol;
    this.notify();
    await this.loadPerformance();
  }

  async loadCalendar(month: string): Promise<void> {
    if (this.token.length === 0 || month.length === 0) {
      return;
    }
    const current = beijingMonthKey(Date.now());
    if (current.length > 0 && month > current) {
      this.calendarError = '不能查看未来月份';
      this.notify();
      return;
    }
    const gen = this.watchGen;
    this.calendarMonth = month;
    const result = await ApiClient.fetchReturnsCalendar(this.baseUrl, this.token, month);
    if (gen !== this.watchGen) {
      return;
    }
    if (result.unauthorized) {
      await this.expireSession(result.message);
      return;
    }
    if (result.data === null) {
      this.calendarDays = [];
      this.calendarMonthPnl = null;
      this.calendarDaysCount = 0;
      this.calendarMonths = [];
      this.calendarError = result.message.length > 0 ? result.message : '收益日历加载失败';
    } else {
      this.calendarDays = result.data.days;
      this.calendarMonthPnl = result.data.monthPnl;
      this.calendarDaysCount = result.data.observationDays;
      this.calendarMonths = result.data.months;
      this.calendarError = '';
    }
    this.notify();
  }

  quoteSymbols(): string[] {
    const symbols: string[] = [];
    for (let index = 0; index < this.positions.length && symbols.length < 50; index++) {
      const symbol = this.positions[index].symbol.trim();
      if (symbol.length === 0 || containsText(symbols, symbol)) {
        continue;
      }
      symbols.push(symbol);
    }
    return symbols;
  }

  private mergeAssetsFromTransactions(rows: TxRow[]): void {
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row.assetId.length === 0) {
        continue;
      }
      if (findAsset(this.ledgerAssets, row.assetId) !== null) {
        continue;
      }
      const asset = new LedgerAsset();
      asset.assetId = row.assetId;
      asset.symbol = row.assetSymbol;
      asset.name = row.assetName;
      asset.cls = row.assetCls;
      this.ledgerAssets.push(asset);
    }
  }

  private rebuildLedger(): void {
    const assets: LedgerAsset[] = [];
    for (let index = 0; index < this.positions.length; index++) {
      const row = this.positions[index];
      if (row.assetId.length === 0 || findAsset(assets, row.assetId) !== null) {
        continue;
      }
      const asset = new LedgerAsset();
      asset.assetId = row.assetId;
      asset.symbol = row.symbol;
      asset.name = row.name;
      asset.cls = row.cls;
      assets.push(asset);
    }
    for (let index = 0; index < this.transactions.length; index++) {
      const row = this.transactions[index];
      if (row.assetId.length === 0 || findAsset(assets, row.assetId) !== null) {
        continue;
      }
      const asset = new LedgerAsset();
      asset.assetId = row.assetId;
      asset.symbol = row.assetSymbol;
      asset.name = row.assetName;
      asset.cls = row.assetCls;
      assets.push(asset);
    }
    for (let index = 0; index < this.ledgerAssets.length; index++) {
      const row = this.ledgerAssets[index];
      if (findAsset(assets, row.assetId) === null) {
        assets.push(row);
      }
    }
    this.ledgerAssets = assets;
  }
}

function containsText(list: string[], value: string): boolean {
  for (let index = 0; index < list.length; index++) {
    if (list[index] === value) {
      return true;
    }
  }
  return false;
}

function findAsset(list: LedgerAsset[], assetId: string): LedgerAsset | null {
  for (let index = 0; index < list.length; index++) {
    if (list[index].assetId === assetId) {
      return list[index];
    }
  }
  return null;
}

function signaledWealth(points: WealthPoint[]): WealthPoint[] {
  const out: WealthPoint[] = [];
  for (let index = 0; index < points.length; index++) {
    const point = points[index];
    if (point.netWorth !== 0 || point.investable !== 0) {
      out.push(point);
    }
  }
  return out;
}
