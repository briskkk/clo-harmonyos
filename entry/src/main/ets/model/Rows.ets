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
  assetName: string = '';
  assetSymbol: string = '';
  assetCls: string = '';
}

export class SummaryData {
  currency: string = 'CNY';
  netWorth: number | null = null;
  dayPnl: number | null = null;
  /** 服务端已换算成百分数。 */
  dayPct: number | null = null;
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
  droppedPositions: number = 0;
}

export class TxPage {
  rows: TxRow[] = [];
  hasMore: boolean = false;
  nextCursor: string = '';
  dropped: number = 0;
}
