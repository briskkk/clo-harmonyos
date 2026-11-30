import { PositionRow } from './Rows';

export class WealthPoint {
  date: string = '';
  netWorth: number = 0;
  investable: number = 0;
}

export class QuoteRow {
  symbol: string = '';
  /** 人民币口径。 */
  price: number = 0;
  prevClose: number | null = null;
  /** 比值，不是百分数。 */
  changePct: number | null = null;
  asOf: string = '';
  tradingDate: string = '';
  source: string = '';
  kind: string = '';
  confidencePct: number | null = null;
  rawPrice: number | null = null;
  rawPrevClose: number | null = null;
}

export class IntradayPoint {
  /** 行情源时间，毫秒。 */
  at: number = 0;
  /** 行情源价格，不在客户端换汇。 */
  price: number = 0;
}

export class IntradaySeries {
  symbol: string = '';
  prevClose: number | null = null;
  source: string = '';
  points: IntradayPoint[] = [];
}

export class OhlcBar {
  date: string = '';
  open: number = 0;
  high: number = 0;
  low: number = 0;
  close: number = 0;
}

export class TradeMark {
  date: string = '';
  type: string = '';
  price: number | null = null;
  quantity: number | null = null;
}

export class AssetDetail {
  assetId: string = '';
  symbol: string = '';
  name: string = '';
  cls: string = '';
  quote: QuoteRow | null = null;
  liveQuote: QuoteRow | null = null;
  bars: OhlcBar[] = [];
  position: PositionRow | null = null;
  marks: TradeMark[] = [];
  intraday: IntradaySeries | null = null;
  intradayError: string = '';
  liveError: string = '';
}

export class PerfPoint {
  date: string = '';
  /** 比值。 */
  pct: number | null = null;
  mwrPct: number | null = null;
  benchmarkPct: number | null = null;
}

export class PerformanceData {
  contributions: number | null = null;
  investmentReturn: number | null = null;
  /** 以下比值字段保持服务端口径。 */
  twrCumulative: number | null = null;
  twrAnnualized: number | null = null;
  xirr: number | null = null;
  maxDrawdown: number | null = null;
  annualizedVolatility: number | null = null;
  benchmarkSymbol: string = '';
  curve: PerfPoint[] = [];
}

export class CalendarTx {
  id: string = '';
  type: string = '';
  assetName: string = '';
  amount: number | null = null;
}

export class CalendarDay {
  date: string = '';
  pnl: number = 0;
  /** 比值。 */
  pnlPct: number | null = null;
  hasGap: boolean = false;
  unsettled: boolean = false;
  valuationStatus: string = '';
  transactions: CalendarTx[] = [];
}

export class MonthPnl {
  month: string = '';
  pnl: number | null = null;
}

export class ReturnsCalendar {
  month: string = '';
  days: CalendarDay[] = [];
  monthPnl: number | null = null;
  observationDays: number = 0;
  months: MonthPnl[] = [];
}

export class WriteResult {
  unauthorized: boolean = false;
  ok: boolean = false;
  conflict: boolean = false;
  replayed: boolean = false;
  message: string = '';
  warning: string = '';
  id: string = '';
}
