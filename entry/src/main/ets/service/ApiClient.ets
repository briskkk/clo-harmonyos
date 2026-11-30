import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { JSON } from '@kit.ArkTS';
import { TX_PAGE_LIMIT, joinApi } from '../common/AppConfig';
import { AccountRow, PositionRow, SummaryData, TxPage, TxRow } from '../model/Rows';
import {
  AssetDetail,
  CalendarDay,
  CalendarTx,
  IntradayPoint,
  IntradaySeries,
  MonthPnl,
  OhlcBar,
  PerfPoint,
  PerformanceData,
  QuoteRow,
  ReturnsCalendar,
  TradeMark,
  WealthPoint,
  WriteResult
} from '../model/Market';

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
  style?: string | null;
  marketGroup?: string | null;
  strategyGroup?: string | null;
  tags?: string[] | null;
}

interface WireNetWorth {
  totalAssets?: number | null;
  liabilities?: number | null;
  netWorth?: number | null;
  investable?: number | null;
  cashLiquidity?: number | null;
  dayPnl?: number | null;
  dayPct?: number | null;
  delta30?: number | null;
  delta30Pct?: number | null;
  updatedAt?: string | null;
}

interface WireAccount {
  id?: string;
  name?: string;
  type?: string;
  institution?: string | null;
  currency?: string;
  marketValue?: number | null;
  dayPnl?: number | null;
  isSettlement?: boolean;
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
  accounts?: WireAccount[];
}

interface WireAsset {
  id?: string;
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

export class PositionListResult {
  unauthorized: boolean = false;
  message: string = '';
  rows: PositionRow[] = [];
  dropped: number = 0;
}

export class DetailResult {
  unauthorized: boolean = false;
  message: string = '';
  detail: AssetDetail | null = null;
}

export class QuoteListResult {
  unauthorized: boolean = false;
  message: string = '';
  provider: string = '';
  quotes: QuoteRow[] = [];
}

export class IntradayResult {
  unauthorized: boolean = false;
  message: string = '';
  asOf: string = '';
  series: IntradaySeries[] = [];
}

export class WealthResult {
  unauthorized: boolean = false;
  message: string = '';
  points: WealthPoint[] = [];
}

export class PerformanceResult {
  unauthorized: boolean = false;
  message: string = '';
  data: PerformanceData | null = null;
}

export class CalendarResult {
  unauthorized: boolean = false;
  message: string = '';
  data: ReturnsCalendar | null = null;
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
  'Idempotency-Key'?: string;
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

function postHeader(token: string, idempotencyKey: string): PostHeader {
  if (token.length > 0 && idempotencyKey.length > 0) {
    const header: PostHeader = {
      'Accept': 'application/json',
      'User-Agent': 'CLO-HarmonyOS/1.0',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ' + token,
      'Idempotency-Key': idempotencyKey
    };
    return header;
  }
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

async function request(url: string, method: http.RequestMethod, token: string, jsonBody: string,
  idempotencyKey: string = ''): Promise<HttpBody> {
  const client = http.createHttp();
  const result = new HttpBody();
  try {
    const response = jsonBody.length > 0
      ? await client.request(url, {
        method: method,
        header: postHeader(token, idempotencyKey),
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
  row.style = readText(raw.style).trim();
  row.marketGroup = readText(raw.marketGroup).trim();
  row.strategyGroup = readText(raw.strategyGroup).trim();
  row.tags = readTags(raw.tags);
  return row;
}

function readTags(raw: string[] | null | undefined): string[] {
  const tags: string[] = [];
  if (raw === undefined || raw === null || !Array.isArray(raw)) {
    return tags;
  }
  for (let index = 0; index < raw.length; index++) {
    const item = raw[index];
    if (typeof item === 'string') {
      const text = item.trim();
      if (text.length > 0) {
        tags.push(text);
      }
    }
  }
  return tags;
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
  data.delta30 = readFinite(net.delta30);
  data.delta30Pct = readFinite(net.delta30Pct);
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
  data.accounts = parseAccounts(parsed.accounts);
  return data;
}

function parseAccounts(raw: WireAccount[] | undefined): AccountRow[] {
  const accounts: AccountRow[] = [];
  if (raw === undefined || !Array.isArray(raw)) {
    return accounts;
  }
  for (let index = 0; index < raw.length; index++) {
    const item = raw[index];
    if (item === undefined || item === null) {
      continue;
    }
    const id = readText(item.id).trim();
    const name = readText(item.name).trim();
    if (id.length === 0 || name.length === 0) {
      continue;
    }
    const account = new AccountRow();
    account.id = id;
    account.name = name;
    account.type = readText(item.type);
    account.institution = readText(item.institution);
    const currency = readText(item.currency).trim();
    account.currency = currency.length > 0 ? currency : 'CNY';
    account.marketValue = readFinite(item.marketValue);
    account.dayPnl = readFinite(item.dayPnl);
    account.isSettlement = item.isSettlement === true;
    accounts.push(account);
  }
  return accounts;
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
  row.assetId = readText(asset.id).trim();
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

interface WireQuote {
  symbol?: string;
  price?: number | null;
  prevClose?: number | null;
  changePct?: number | null;
  asOf?: string;
  tradingDate?: string | null;
  source?: string;
  kind?: string;
  confidencePct?: number | null;
  rawPrice?: number | null;
  rawPrevClose?: number | null;
}

interface WirePrices extends WireError {
  provider?: string;
  quotes?: WireQuote[];
}

interface WireBar {
  date?: string;
  open?: number | null;
  high?: number | null;
  low?: number | null;
  close?: number | null;
}

interface WireMark {
  date?: string;
  type?: string;
  price?: number | null;
  quantity?: number | null;
}

interface WireDetail extends WireError {
  assetId?: string;
  symbol?: string;
  name?: string;
  cls?: string;
  quote?: WireQuote | null;
  bars?: WireBar[];
  position?: WirePosition | null;
  marks?: WireMark[];
}

interface WirePerfPoint {
  date?: string;
  pct?: number | null;
  mwrPct?: number | null;
  benchmarkPct?: number | null;
  valuationStatus?: string | null;
}

interface WirePerformance extends WireError {
  contributions?: number | null;
  investmentReturn?: number | null;
  twrCumulative?: number | null;
  twrAnnualized?: number | null;
  xirr?: number | null;
  maxDrawdown?: number | null;
  annualizedVolatility?: number | null;
  benchmarkSymbol?: string;
  curve?: WirePerfPoint[];
}

interface WireWealthPoint {
  date?: string;
  month?: string;
  netWorth?: number | null;
  investable?: number | null;
}

interface WireWealth extends WireError {
  series?: WireWealthPoint[];
  months?: WireWealthPoint[];
}

interface WireCalendarTx {
  id?: string;
  type?: string;
  assetName?: string;
  amount?: number | null;
}

interface WireCalendarDay {
  date?: string;
  pnl?: number | null;
  pnlPct?: number | null;
  hasGap?: boolean;
  unsettled?: boolean;
  valuationStatus?: string;
  transactions?: WireCalendarTx[];
}

interface WireMonthPnl {
  month?: string;
  pnl?: number | null;
}

interface WireMonthSummary {
  pnl?: number | null;
  observationDays?: number | null;
}

interface WireYearSummary {
  months?: WireMonthPnl[];
}

interface WireCalendar extends WireError {
  month?: string;
  days?: WireCalendarDay[];
  monthSummary?: WireMonthSummary;
  yearSummary?: WireYearSummary;
}

interface WireWrite extends WireError {
  id?: string;
  replayed?: boolean;
  warning?: string | null;
}

function parseQuote(raw: WireQuote | null | undefined): QuoteRow | null {
  if (raw === undefined || raw === null) {
    return null;
  }
  const symbol = readText(raw.symbol).trim();
  const price = readFinite(raw.price);
  if (symbol.length === 0 || price === null) {
    return null;
  }
  const quote = new QuoteRow();
  quote.symbol = symbol;
  quote.price = price;
  quote.prevClose = readFinite(raw.prevClose);
  quote.changePct = readFinite(raw.changePct);
  quote.asOf = readText(raw.asOf);
  quote.tradingDate = readText(raw.tradingDate);
  quote.source = readText(raw.source);
  quote.kind = readText(raw.kind);
  quote.confidencePct = readFinite(raw.confidencePct);
  quote.rawPrice = readFinite(raw.rawPrice);
  quote.rawPrevClose = readFinite(raw.rawPrevClose);
  return quote;
}

function parseQuotes(body: string): QuoteListResult | null {
  const parsed = parseJsonObject(body) as WirePrices | null;
  if (parsed === null || parsed.quotes === undefined || !Array.isArray(parsed.quotes)) {
    return null;
  }
  const result = new QuoteListResult();
  result.provider = readText(parsed.provider);
  for (let index = 0; index < parsed.quotes.length; index++) {
    const quote = parseQuote(parsed.quotes[index]);
    if (quote !== null) {
      result.quotes.push(quote);
    }
  }
  return result;
}

function esRoot(body: string): ESObject | null {
  const parsed = parseJsonObject(body);
  if (parsed === null) {
    return null;
  }
  return parsed as ESObject;
}

function esNumber(host: ESObject, key: string): number | null {
  const value = host[key] as number | null | undefined;
  if (typeof value !== 'number' || !Number.isFinite(value)) {
    return null;
  }
  return value;
}

function esText(host: ESObject, key: string): string {
  const value = host[key] as string | null | undefined;
  if (typeof value !== 'string') {
    return '';
  }
  return value;
}

function parseIntraday(body: string): IntradayResult | null {
  const root = esRoot(body);
  if (root === null) {
    return null;
  }
  const seriesRaw = root['series'] as Object | null | undefined;
  if (seriesRaw === undefined || seriesRaw === null || Array.isArray(seriesRaw)) {
    return null;
  }
  const result = new IntradayResult();
  result.asOf = esText(root, 'asOf');
  const series = seriesRaw as ESObject;
  const keys = Object.keys(series as Object);
  for (let index = 0; index < keys.length; index++) {
    const key = keys[index];
    const itemRaw = series[key] as Object | null | undefined;
    if (itemRaw === undefined || itemRaw === null || Array.isArray(itemRaw)) {
      continue;
    }
    const item = itemRaw as ESObject;
    const row = new IntradaySeries();
    const symbol = esText(item, 'symbol').trim();
    row.symbol = symbol.length > 0 ? symbol : key;
    row.source = esText(item, 'source');
    row.prevClose = esNumber(item, 'prevClose');
    const pointsRaw = item['points'] as Object[] | null | undefined;
    if (pointsRaw !== undefined && pointsRaw !== null && Array.isArray(pointsRaw)) {
      for (let pointIndex = 0; pointIndex < pointsRaw.length; pointIndex++) {
        const pointRaw = pointsRaw[pointIndex];
        if (pointRaw === undefined || pointRaw === null || Array.isArray(pointRaw)) {
          continue;
        }
        const pointHost = pointRaw as ESObject;
        const at = esNumber(pointHost, 't');
        const price = esNumber(pointHost, 'price');
        if (at === null || price === null) {
          continue;
        }
        const point = new IntradayPoint();
        point.at = at;
        point.price = price;
        row.points.push(point);
      }
    }
    if (row.symbol.length > 0) {
      result.series.push(row);
    }
  }
  return result;
}

function parseBars(raw: WireBar[] | undefined): OhlcBar[] {
  const bars: OhlcBar[] = [];
  if (raw === undefined || !Array.isArray(raw)) {
    return bars;
  }
  for (let index = 0; index < raw.length; index++) {
    const item = raw[index];
    if (item === undefined || item === null) {
      continue;
    }
    const close = readFinite(item.close);
    const date = readText(item.date).trim();
    if (close === null || date.length === 0) {
      continue;
    }
    const bar = new OhlcBar();
    bar.date = date;
    const open = readFinite(item.open);
    const high = readFinite(item.high);
    const low = readFinite(item.low);
    bar.open = open === null ? close : open;
    bar.high = high === null ? close : high;
    bar.low = low === null ? close : low;
    bar.close = close;
    bars.push(bar);
  }
  return bars;
}

function parseMarks(raw: WireMark[] | undefined): TradeMark[] {
  const marks: TradeMark[] = [];
  if (raw === undefined || !Array.isArray(raw)) {
    return marks;
  }
  for (let index = 0; index < raw.length; index++) {
    const item = raw[index];
    if (item === undefined || item === null) {
      continue;
    }
    const date = readText(item.date).trim();
    const type = readText(item.type).trim();
    if (date.length === 0 || (type !== 'BUY' && type !== 'SELL')) {
      continue;
    }
    const mark = new TradeMark();
    mark.date = date;
    mark.type = type;
    mark.price = readFinite(item.price);
    mark.quantity = readFinite(item.quantity);
    marks.push(mark);
  }
  return marks;
}

function parseDetail(body: string): AssetDetail | null {
  const parsed = parseJsonObject(body) as WireDetail | null;
  if (parsed === null || parsed.ok !== true) {
    return null;
  }
  const assetId = readText(parsed.assetId).trim();
  const name = readText(parsed.name).trim();
  const symbol = readText(parsed.symbol).trim();
  if (assetId.length === 0 || (name.length === 0 && symbol.length === 0)) {
    return null;
  }
  const detail = new AssetDetail();
  detail.assetId = assetId;
  detail.symbol = symbol;
  detail.name = name.length > 0 ? name : symbol;
  detail.cls = readText(parsed.cls);
  detail.quote = parseQuote(parsed.quote);
  detail.bars = parseBars(parsed.bars);
  if (parsed.position !== undefined && parsed.position !== null) {
    detail.position = parsePosition(parsed.position);
  }
  detail.marks = parseMarks(parsed.marks);
  return detail;
}

function parseWealthPoints(raw: WireWealthPoint[] | undefined, monthField: boolean): WealthPoint[] {
  const points: WealthPoint[] = [];
  if (raw === undefined || !Array.isArray(raw)) {
    return points;
  }
  for (let index = 0; index < raw.length; index++) {
    const item = raw[index];
    if (item === undefined || item === null) {
      continue;
    }
    const date = monthField ? readText(item.month).trim() : readText(item.date).trim();
    const netWorth = readFinite(item.netWorth);
    const investable = readFinite(item.investable);
    if (date.length === 0 || netWorth === null || investable === null) {
      continue;
    }
    const point = new WealthPoint();
    point.date = date;
    point.netWorth = netWorth;
    point.investable = investable;
    points.push(point);
  }
  return points;
}

function parseSnapshotSeries(body: string): WealthPoint[] | null {
  const parsed = parseJsonObject(body) as WireWealth | null;
  if (parsed === null || parsed.series === undefined || !Array.isArray(parsed.series)) {
    return null;
  }
  return parseWealthPoints(parsed.series, false);
}

function parseMonthlySeries(body: string): WealthPoint[] | null {
  const parsed = parseJsonObject(body) as WireWealth | null;
  if (parsed === null || parsed.months === undefined || !Array.isArray(parsed.months)) {
    return null;
  }
  return parseWealthPoints(parsed.months, true);
}

function parsePerformance(body: string): PerformanceData | null {
  const parsed = parseJsonObject(body) as WirePerformance | null;
  if (parsed === null || parsed.curve === undefined || !Array.isArray(parsed.curve)) {
    return null;
  }
  const data = new PerformanceData();
  data.contributions = readFinite(parsed.contributions);
  data.investmentReturn = readFinite(parsed.investmentReturn);
  data.twrCumulative = readFinite(parsed.twrCumulative);
  data.twrAnnualized = readFinite(parsed.twrAnnualized);
  data.xirr = readFinite(parsed.xirr);
  data.maxDrawdown = readFinite(parsed.maxDrawdown);
  data.annualizedVolatility = readFinite(parsed.annualizedVolatility);
  data.benchmarkSymbol = readText(parsed.benchmarkSymbol);
  for (let index = 0; index < parsed.curve.length; index++) {
    const item = parsed.curve[index];
    if (item === undefined || item === null) {
      continue;
    }
    const date = readText(item.date).trim();
    if (date.length === 0) {
      continue;
    }
    const point = new PerfPoint();
    point.date = date;
    point.pct = readFinite(item.pct);
    point.mwrPct = readFinite(item.mwrPct);
    point.benchmarkPct = readFinite(item.benchmarkPct);
    data.curve.push(point);
  }
  return data;
}

function parseCalendar(body: string): ReturnsCalendar | null {
  const parsed = parseJsonObject(body) as WireCalendar | null;
  if (parsed === null || parsed.ok !== true || parsed.days === undefined || !Array.isArray(parsed.days)) {
    return null;
  }
  const data = new ReturnsCalendar();
  data.month = readText(parsed.month);
  if (parsed.monthSummary !== undefined && parsed.monthSummary !== null) {
    data.monthPnl = readFinite(parsed.monthSummary.pnl);
    const days = readFinite(parsed.monthSummary.observationDays);
    data.observationDays = days === null ? 0 : days;
  }
  for (let index = 0; index < parsed.days.length; index++) {
    const item = parsed.days[index];
    if (item === undefined || item === null) {
      continue;
    }
    const date = readText(item.date).trim();
    const pnl = readFinite(item.pnl);
    if (date.length === 0 || pnl === null) {
      continue;
    }
    const day = new CalendarDay();
    day.date = date;
    day.pnl = pnl;
    day.pnlPct = readFinite(item.pnlPct);
    day.hasGap = item.hasGap === true;
    day.unsettled = item.unsettled === true;
    day.valuationStatus = readText(item.valuationStatus);
    if (item.transactions !== undefined && Array.isArray(item.transactions)) {
      for (let txIndex = 0; txIndex < item.transactions.length; txIndex++) {
        const txRaw = item.transactions[txIndex];
        if (txRaw === undefined || txRaw === null) {
          continue;
        }
        const tx = new CalendarTx();
        tx.id = readText(txRaw.id);
        tx.type = readText(txRaw.type);
        tx.assetName = readText(txRaw.assetName);
        tx.amount = readFinite(txRaw.amount);
        if (tx.assetName.length > 0) {
          day.transactions.push(tx);
        }
      }
    }
    data.days.push(day);
  }
  if (parsed.yearSummary !== undefined && parsed.yearSummary !== null && parsed.yearSummary.months !== undefined &&
    Array.isArray(parsed.yearSummary.months)) {
    for (let index = 0; index < parsed.yearSummary.months.length; index++) {
      const item = parsed.yearSummary.months[index];
      if (item === undefined || item === null) {
        continue;
      }
      const month = readText(item.month).trim();
      if (month.length === 0) {
        continue;
      }
      const row = new MonthPnl();
      row.month = month;
      row.pnl = readFinite(item.pnl);
      data.months.push(row);
    }
  }
  return data;
}

function symbolQuery(symbols: string[], limit: number): string {
  let out = '';
  let count = 0;
  for (let index = 0; index < symbols.length && count < limit; index++) {
    const symbol = symbols[index].trim();
    if (symbol.length === 0 || symbol.indexOf(',') >= 0 || symbol.indexOf('&') >= 0 || symbol.indexOf(' ') >= 0) {
      continue;
    }
    if (out.length > 0) {
      out += ',';
    }
    out += encodeURIComponent(symbol);
    count++;
  }
  return out;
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

  static async fetchTransactionPage(baseUrl: string, token: string, cursor: string, limit: number): Promise<TxResult> {
    let size = limit;
    if (!Number.isFinite(size) || size < 1) {
      size = TX_PAGE_LIMIT;
    }
    if (size > 200) {
      size = 200;
    }
    let path = '/api/transactions?limit=' + Math.trunc(size).toString();
    if (cursor.length > 0) {
      path += '&cursor=' + encodeURIComponent(cursor);
    }
    return finishTx(baseUrl, token, path);
  }

  static async fetchPositions(baseUrl: string, token: string): Promise<PositionListResult> {
    const result = new PositionListResult();
    const httpResult = await request(joinApi(baseUrl, '/api/positions'), http.RequestMethod.GET, token, '');
    if (httpResult.transportError.length > 0) {
      result.message = httpResult.transportError;
      return result;
    }
    if (httpResult.status === 401) {
      result.unauthorized = true;
      result.message = '登录已失效，请重新登录';
      return result;
    }
    const parsed = parseJsonObject(httpResult.body) as WireSummary | null;
    if (httpResult.status === 200 && parsed !== null && parsed.ok === true && parsed.positions !== undefined &&
      Array.isArray(parsed.positions)) {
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
          result.rows.push(row);
        }
      }
      result.rows.sort((left: PositionRow, right: PositionRow) => right.marketValue - left.marketValue);
      result.dropped = dropped;
      return result;
    }
    result.message = serverMessage(httpResult.status, httpResult.body);
    return result;
  }

  static async fetchAssetDetail(baseUrl: string, token: string, assetId: string): Promise<DetailResult> {
    const result = new DetailResult();
    const path = '/api/positions/' + encodeURIComponent(assetId);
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
    const detail = parseDetail(httpResult.body);
    if (httpResult.status === 200 && detail !== null) {
      result.detail = detail;
      return result;
    }
    result.message = serverMessage(httpResult.status, httpResult.body);
    return result;
  }

  static async fetchPrices(baseUrl: string, token: string, symbols: string[]): Promise<QuoteListResult> {
    const result = new QuoteListResult();
    const query = symbolQuery(symbols, 50);
    if (query.length === 0) {
      return result;
    }
    const httpResult = await request(joinApi(baseUrl, '/api/prices?symbols=' + query), http.RequestMethod.GET, token, '');
    if (httpResult.transportError.length > 0) {
      result.message = httpResult.transportError;
      return result;
    }
    if (httpResult.status === 401) {
      result.unauthorized = true;
      result.message = '登录已失效，请重新登录';
      return result;
    }
    const parsed = parseQuotes(httpResult.body);
    if (httpResult.status === 200 && parsed !== null) {
      parsed.unauthorized = false;
      return parsed;
    }
    result.message = serverMessage(httpResult.status, httpResult.body);
    return result;
  }

  static async fetchIntraday(baseUrl: string, token: string, symbols: string[]): Promise<IntradayResult> {
    const query = symbols.length === 1 && symbols[0] === 'all' ? 'all' : symbolQuery(symbols, 30);
    return loadIntraday(baseUrl, token, query);
  }

  static async fetchSnapshotSeries(baseUrl: string, token: string): Promise<WealthResult> {
    const result = new WealthResult();
    const httpResult = await request(joinApi(baseUrl, '/api/assets'), http.RequestMethod.GET, token, '');
    if (httpResult.transportError.length > 0) {
      result.message = httpResult.transportError;
      return result;
    }
    if (httpResult.status === 401) {
      result.unauthorized = true;
      result.message = '登录已失效，请重新登录';
      return result;
    }
    const points = parseSnapshotSeries(httpResult.body);
    if (httpResult.status === 200 && points !== null) {
      result.points = points;
      return result;
    }
    result.message = serverMessage(httpResult.status, httpResult.body);
    return result;
  }

  static async fetchMonthlyTrend(baseUrl: string, token: string): Promise<WealthResult> {
    const result = new WealthResult();
    const httpResult = await request(joinApi(baseUrl, '/api/monthly-trend?months=12'), http.RequestMethod.GET, token, '');
    if (httpResult.transportError.length > 0) {
      result.message = httpResult.transportError;
      return result;
    }
    if (httpResult.status === 401) {
      result.unauthorized = true;
      result.message = '登录已失效，请重新登录';
      return result;
    }
    const points = parseMonthlySeries(httpResult.body);
    if (httpResult.status === 200 && points !== null) {
      result.points = points;
      return result;
    }
    result.message = serverMessage(httpResult.status, httpResult.body);
    return result;
  }

  static async fetchPerformance(baseUrl: string, token: string, benchmark: string): Promise<PerformanceResult> {
    const result = new PerformanceResult();
    let path = '/api/performance';
    if (benchmark.length > 0) {
      path += '?benchmark=' + encodeURIComponent(benchmark);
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
    const data = parsePerformance(httpResult.body);
    if (httpResult.status === 200 && data !== null) {
      result.data = data;
      return result;
    }
    result.message = serverMessage(httpResult.status, httpResult.body);
    return result;
  }

  static async fetchReturnsCalendar(baseUrl: string, token: string, month: string): Promise<CalendarResult> {
    const result = new CalendarResult();
    const path = '/api/mobile/returns-calendar?month=' + encodeURIComponent(month);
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
    const data = parseCalendar(httpResult.body);
    if (httpResult.status === 200 && data !== null) {
      result.data = data;
      return result;
    }
    result.message = serverMessage(httpResult.status, httpResult.body);
    return result;
  }

  static async postTransaction(baseUrl: string, token: string, body: string, idempotencyKey: string): Promise<WriteResult> {
    const result = new WriteResult();
    const httpResult = await request(joinApi(baseUrl, '/api/transactions'), http.RequestMethod.POST, token, body, idempotencyKey);
    if (httpResult.transportError.length > 0) {
      result.message = httpResult.transportError;
      return result;
    }
    if (httpResult.status === 401) {
      result.unauthorized = true;
      result.message = '登录已失效，请重新登录';
      return result;
    }
    const parsed = parseJsonObject(httpResult.body) as WireWrite | null;
    if (httpResult.status === 200 && parsed !== null && parsed.ok === true) {
      result.ok = true;
      result.id = readText(parsed.id);
      result.replayed = parsed.replayed === true;
      result.warning = readText(parsed.warning);
      return result;
    }
    result.conflict = httpResult.status === 409;
    result.message = serverMessage(httpResult.status, httpResult.body);
    return result;
  }
}

async function finishTx(baseUrl: string, token: string, path: string): Promise<TxResult> {
  const result = new TxResult();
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

async function loadIntraday(baseUrl: string, token: string, query: string): Promise<IntradayResult> {
  const result = new IntradayResult();
  if (query.length === 0) {
    return result;
  }
  const httpResult = await request(joinApi(baseUrl, '/api/intraday?symbols=' + query), http.RequestMethod.GET, token, '');
  if (httpResult.transportError.length > 0) {
    result.message = httpResult.transportError;
    return result;
  }
  if (httpResult.status === 401) {
    result.unauthorized = true;
    result.message = '登录已失效，请重新登录';
    return result;
  }
  const parsed = parseIntraday(httpResult.body);
  if (httpResult.status === 200 && parsed !== null) {
    return parsed;
  }
  result.message = serverMessage(httpResult.status, httpResult.body);
  return result;
}
