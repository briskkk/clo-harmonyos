export class PositionRow {
  assetId: string = '';
  symbol: string = '';
  name: string = '';
  cls: string = '';
  quantity: number = 0;
  availableQty: number | null = null;
  avgCost: number | null = null;
  marketValue: number = 0;
  dayPnl: number | null = null;
  /** 服务端比值，不是百分数。 */
  dayPnlPct: number | null = null;
  source: string = '';
  confidencePct: number | null = null;
  manual: boolean = false;
  style: string = '';
  marketGroup: string = '';
  strategyGroup: string = '';
  tags: string[] = [];
}

export class TxRow {
  id: string = '';
  type: string = '';
  occurredAt: string = '';
  amount: number = 0;
  fee: number = 0;
  quantity: number | null = null;
  price: number | null = null;
  navSource: string = '';
  note: string = '';
  internal: boolean = false;
  assetId: string = '';
  assetName: string = '';
  assetSymbol: string = '';
  assetCls: string = '';
}

export class AccountRow {
  id: string = '';
  name: string = '';
  type: string = '';
  institution: string = '';
  currency: string = 'CNY';
  marketValue: number | null = null;
  dayPnl: number | null = null;
  isSettlement: boolean = false;
}

export class LedgerAsset {
  assetId: string = '';
  symbol: string = '';
  name: string = '';
  cls: string = '';
}

export class SummaryData {
  currency: string = 'CNY';
  netWorth: number | null = null;
  dayPnl: number | null = null;
  /** 服务端已换算成百分数。 */
  dayPct: number | null = null;
  /** 服务端已换算成百分数，与 dayPct 相同。 */
  delta30: number | null = null;
  delta30Pct: number | null = null;
  investable: number | null = null;
  totalAssets: number | null = null;
  liabilities: number | null = null;
  cashLiquidity: number | null = null;
  inTransitTotal: number | null = null;
  inTransitPurchase: number | null = null;
  inTransitRedemption: number | null = null;
  updatedAt: string = '';
  ledgerHash: string = '';
  ledgerTxCount: number | null = null;
  positions: PositionRow[] = [];
  accounts: AccountRow[] = [];
  droppedPositions: number = 0;
}

export class TxPage {
  rows: TxRow[] = [];
  hasMore: boolean = false;
  nextCursor: string = '';
  dropped: number = 0;
}
