import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { JSON } from '@kit.ArkTS';
import { TX_PAGE_LIMIT, joinApi } from '../common/AppConfig';
import { PositionRow, SummaryData, TxPage, TxRow } from '../model/Rows';

const TAG = 'FamilyWealth';
const DOMAIN = 0xF001;

interface WireError {
  ok?: boolean;
  error?: string;
}

interface WireLogin extends WireError {
  token?: string;
}

interface WirePosition {
  assetId?: string;
  symbol?: string;
  name?: string;
  cls?: string;
  quantity?: number | null;
  availableQty?: number | null;
  avgCost?: number | null;
  marketValue?: number | null;
  dayPnl?: number | null;
  dayPnlPct?: number | null;
  source?: string;
  confidencePct?: number | null;
  manual?: boolean;
}

interface WireNetWorth {
  totalAssets?: number | null;
  liabilities?: number | null;
  netWorth?: number | null;
  investable?: number | null;
  cashLiquidity?: number | null;
  dayPnl?: number | null;
  dayPct?: number | null;
  updatedAt?: string | null;
}

interface WireInTransit {
  total?: number | null;
  purchase?: number | null;
  redemption?: number | null;
}

interface WireLedger {
  hash?: string | null;
  txCount?: number | null;
}

interface WireSummary extends WireError {
  currency?: string;
  netWorth?: WireNetWorth;
  inTransit?: WireInTransit;
  ledger?: WireLedger;
  positions?: WirePosition[];
}

interface WireAsset {
  symbol?: string;
  name?: string;
  cls?: string;
}

interface WireTx {
  id?: string;
  type?: string;
  occurredAt?: string;
  amount?: number | null;
  fee?: number | null;
  quantity?: number | null;
  price?: number | null;
  navSource?: string | null;
  note?: string | null;
  internal?: boolean;
  asset?: WireAsset;
}

interface WirePage {
  hasMore?: boolean;
  nextCursor?: string | null;
}

interface WireTxList extends WireError {
  transactions?: WireTx[];
  page?: WirePage;
}

class HttpBody {
  status: number = 0;
  body: string = '';
  transportError: string = '';
}

export class LoginResult {
  token: string = '';
  message: string = '';
}

export class SummaryResult {
  unauthorized: boolean = false;
  message: string = '';
  data: SummaryData | null = null;
}

export class TxResult {
  unauthorized: boolean = false;
  message: string = '';
  page: TxPage | null = null;
}

function transportMessage(error: Object): string {
  const coded = error as BusinessError;
  const code = coded.code;
  if (code === 2300997) {
    return '当前系统拦截了明文 HTTP。请改用 HTTPS。';
  }
  if (typeof code === 'number') {
    return '无法连接服务器（' + code.toString() + '）';
  }
  return '无法连接服务器';
}

interface GetHeader {
  Accept: string;
  'User-Agent': string;
  Authorization?: string;
}

interface PostHeader {
  Accept: string;
  'User-Agent': string;
  'Content-Type': string;
  Authorization?: string;
}

function loginBody(email: string, password: string): string {
  return '{"email":' + JSON.stringify(email) + ',"password":' + JSON.stringify(password) + '}';
}

function getHeader(token: string): GetHeader {
  if (token.length > 0) {
    const header: GetHeader = {
      'Accept': 'application/json',
      'User-Agent': 'CLO-HarmonyOS/1.0',
      'Authorization': 'Bearer ' + token
    };
    return header;
  }
  const header: GetHeader = {
    'Accept': 'application/json',
    'User-Agent': 'CLO-HarmonyOS/1.0'
  };
  return header;
}

function postHeader(token: string): PostHeader {
  if (token.length > 0) {
    const header: PostHeader = {
      'Accept': 'application/json',
      'User-Agent': 'CLO-HarmonyOS/1.0',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ' + token
    };
    return header;
  }
  const header: PostHeader = {
    'Accept': 'application/json',
    'User-Agent': 'CLO-HarmonyOS/1.0',
    'Content-Type': 'application/json'
  };
  return header;
}

function readText(value: string | null | undefined): string {
  if (value === undefined || value === null) {
    return '';
  }
  return value;
}

function readFinite(value: number | null | undefined): number | null {
  if (value === undefined || value === null) {
    return null;
  }
  if (typeof value !== 'number' || !Number.isFinite(value)) {
    return null;
  }
  return value;
}

function parseJsonObject(text: string): Object | null {
  if (text.length === 0) {
    return null;
  }
  try {
    const value: Object | null = JSON.parse(text);
    if (value === null || Array.isArray(value)) {
      return null;
    }
    return value;
  } catch (error) {
    hilog.error(DOMAIN, TAG, 'JSON parse failed: %{public}s', transportMessage(error as Object));
    return null;
  }
}

function serverMessage(status: number, body: string): string {
  const parsed = parseJsonObject(body) as WireError | null;
  if (parsed !== null && parsed.error !== undefined && parsed.error.length > 0) {
    return parsed.error;
  }
  return '请求失败（HTTP ' + status.toString() + '）';
}

async function request(url: string, method: http.RequestMethod, token: string, jsonBody: string): Promise<HttpBody> {
  const client = http.createHttp();
  const result = new HttpBody();
  try {
    const response = jsonBody.length > 0
      ? await client.request(url, {
        method: method,
        header: postHeader(token),
        extraData: jsonBody,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000,
        readTimeout: 20000,
        usingCache: false
      })
      : await client.request(url, {
        method: method,
        header: getHeader(token),
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000,
        readTimeout: 20000,
        usingCache: false
      });
    result.status = response.responseCode;
    if (typeof response.result === 'string') {
      result.body = response.result;
    }
    hilog.info(DOMAIN, TAG, 'response %{public}d', result.status);
  } catch (error) {
    result.transportError = transportMessage(error as Object);
    hilog.error(DOMAIN, TAG, 'request failed: %{public}s', result.transportError);
  } finally {
    client.destroy();
  }
  return result;
}

function parsePosition(raw: WirePosition): PositionRow | null {
  const assetId = readText(raw.assetId).trim();
  const name = readText(raw.name).trim();
  const symbol = readText(raw.symbol).trim();
  const marketValue = readFinite(raw.marketValue);
  if (assetId.length === 0 || (name.length === 0 && symbol.length === 0) || marketValue === null) {
    return null;
  }
  const quantity = readFinite(raw.quantity);
  if (quantity === null) {
    return null;
  }
  const row = new PositionRow();
  row.assetId = assetId;
  row.symbol = symbol;
  row.name = name.length > 0 ? name : symbol;
  row.cls = readText(raw.cls);
  row.quantity = quantity;
  row.availableQty = readFinite(raw.availableQty);
  row.avgCost = readFinite(raw.avgCost);
  row.marketValue = marketValue;
  row.dayPnl = readFinite(raw.dayPnl);
  row.dayPnlPct = readFinite(raw.dayPnlPct);
  row.source = readText(raw.source);
  row.confidencePct = readFinite(raw.confidencePct);
  row.manual = raw.manual === true;
  return row;
}

function parseSummary(body: string): SummaryData | null {
  const parsed = parseJsonObject(body) as WireSummary | null;
  if (parsed === null || parsed.ok !== true || parsed.netWorth === undefined || parsed.netWorth === null ||
    parsed.positions === undefined) {
    return null;
  }
  if (!Array.isArray(parsed.positions)) {
    return null;
  }
  const data = new SummaryData();
  const currency = readText(parsed.currency).trim();
  data.currency = currency.length > 0 ? currency : 'CNY';
  const net = parsed.netWorth;
  data.netWorth = readFinite(net.netWorth);
  data.dayPnl = readFinite(net.dayPnl);
  data.dayPct = readFinite(net.dayPct);
  data.investable = readFinite(net.investable);
  data.totalAssets = readFinite(net.totalAssets);
  data.liabilities = readFinite(net.liabilities);
  data.cashLiquidity = readFinite(net.cashLiquidity);
  data.updatedAt = readText(net.updatedAt);
  if (parsed.inTransit !== undefined && parsed.inTransit !== null) {
    data.inTransitTotal = readFinite(parsed.inTransit.total);
    data.inTransitPurchase = readFinite(parsed.inTransit.purchase);
    data.inTransitRedemption = readFinite(parsed.inTransit.redemption);
  }
  if (parsed.ledger !== undefined && parsed.ledger !== null) {
    data.ledgerHash = readText(parsed.ledger.hash);
    data.ledgerTxCount = readFinite(parsed.ledger.txCount);
  }
  const rows: PositionRow[] = [];
  let dropped = 0;
  for (let index = 0; index < parsed.positions.length; index++) {
    const raw = parsed.positions[index];
    if (raw === undefined || raw === null) {
      dropped++;
      continue;
    }
    const row = parsePosition(raw);
    if (row === null) {
      dropped++;
    } else {
      rows.push(row);
    }
  }
  rows.sort((left: PositionRow, right: PositionRow) => right.marketValue - left.marketValue);
  data.positions = rows;
  data.droppedPositions = dropped;
  return data;
}

function parseTx(raw: WireTx): TxRow | null {
  const id = readText(raw.id).trim();
  const type = readText(raw.type).trim();
  const amount = readFinite(raw.amount);
  if (id.length === 0 || type.length === 0 || amount === null) {
    return null;
  }
  const asset = raw.asset;
  if (asset === undefined || asset === null) {
    return null;
  }
  const assetName = readText(asset.name).trim();
  const assetSymbol = readText(asset.symbol).trim();
  if (assetName.length === 0 && assetSymbol.length === 0) {
    return null;
  }
  const row = new TxRow();
  row.id = id;
  row.type = type;
  row.occurredAt = readText(raw.occurredAt);
  row.amount = amount;
  const fee = readFinite(raw.fee);
  row.fee = fee === null ? 0 : fee;
  row.quantity = readFinite(raw.quantity);
  row.price = readFinite(raw.price);
  row.navSource = readText(raw.navSource);
  row.note = readText(raw.note);
  row.internal = raw.internal === true;
  row.assetName = assetName.length > 0 ? assetName : assetSymbol;
  row.assetSymbol = assetSymbol;
  row.assetCls = readText(asset.cls);
  return row;
}

function parseTxPage(body: string): TxPage | null {
  const parsed = parseJsonObject(body) as WireTxList | null;
  if (parsed === null || parsed.ok !== true || parsed.transactions === undefined || !Array.isArray(parsed.transactions)) {
    return null;
  }
  const page = new TxPage();
  const rows: TxRow[] = [];
  let dropped = 0;
  for (let index = 0; index < parsed.transactions.length; index++) {
    const raw = parsed.transactions[index];
    if (raw === undefined || raw === null) {
      dropped++;
      continue;
    }
    const row = parseTx(raw);
    if (row === null) {
      dropped++;
    } else {
      rows.push(row);
    }
  }
  page.rows = rows;
  page.dropped = dropped;
  if (parsed.page !== undefined) {
    page.hasMore = parsed.page.hasMore === true;
    page.nextCursor = readText(parsed.page.nextCursor).trim();
  }
  return page;
}

export class ApiClient {
  static async login(baseUrl: string, email: string, password: string): Promise<LoginResult> {
    const result = new LoginResult();
    const body = loginBody(email, password);
    const httpResult = await request(joinApi(baseUrl, '/api/auth/login'), http.RequestMethod.POST, '', body);
    if (httpResult.transportError.length > 0) {
      result.message = httpResult.transportError;
      return result;
    }
    const parsed = parseJsonObject(httpResult.body) as WireLogin | null;
    const token = parsed === null ? '' : readText(parsed.token).trim();
    if (httpResult.status === 200 && parsed !== null && parsed.ok === true && token.length > 0 && token.indexOf(' ') < 0) {
      result.token = token;
      return result;
    }
    result.message = serverMessage(httpResult.status, httpResult.body);
    return result;
  }

  static async logout(baseUrl: string, token: string): Promise<void> {
    await request(joinApi(baseUrl, '/api/auth/logout'), http.RequestMethod.POST, token, '{}');
  }

  static async fetchSummary(baseUrl: string, token: string): Promise<SummaryResult> {
    const result = new SummaryResult();
    const httpResult = await request(joinApi(baseUrl, '/api/mobile/summary'), http.RequestMethod.GET, token, '');
    if (httpResult.transportError.length > 0) {
      result.message = httpResult.transportError;
      return result;
    }
    if (httpResult.status === 401) {
      result.unauthorized = true;
      result.message = '登录已失效，请重新登录';
      return result;
    }
    const data = parseSummary(httpResult.body);
    if (httpResult.status === 200 && data !== null) {
      result.data = data;
      return result;
    }
    result.message = serverMessage(httpResult.status, httpResult.body);
    return result;
  }

  static async fetchTransactions(baseUrl: string, token: string, cursor: string): Promise<TxResult> {
    const result = new TxResult();
    let path = '/api/transactions?limit=' + TX_PAGE_LIMIT.toString();
    if (cursor.length > 0) {
      path += '&cursor=' + encodeURIComponent(cursor);
    }
    const httpResult = await request(joinApi(baseUrl, path), http.RequestMethod.GET, token, '');
    if (httpResult.transportError.length > 0) {
      result.message = httpResult.transportError;
      return result;
    }
    if (httpResult.status === 401) {
      result.unauthorized = true;
      result.message = '登录已失效，请重新登录';
      return result;
    }
    const page = parseTxPage(httpResult.body);
    if (httpResult.status === 200 && page !== null) {
      result.page = page;
      return result;
    }
    result.message = serverMessage(httpResult.status, httpResult.body);
    return result;
  }
}
