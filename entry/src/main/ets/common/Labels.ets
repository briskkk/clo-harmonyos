/** 与 compounding-life-os src/lib/labels.ts 保持同一中文口径。未知代码原样显示。 */

export function txTypeLabel(type: string): string {
  if (type === 'BUY') {
    return '买入';
  }
  if (type === 'SELL') {
    return '卖出';
  }
  if (type === 'DIVIDEND') {
    return '分红';
  }
  if (type === 'INTEREST') {
    return '利息';
  }
  if (type === 'FEE') {
    return '费用';
  }
  if (type === 'DEPOSIT') {
    return '存入';
  }
  if (type === 'WITHDRAW') {
    return '取出';
  }
  if (type === 'TRANSFER_IN') {
    return '转入';
  }
  if (type === 'TRANSFER_OUT') {
    return '转出';
  }
  if (type === 'VALUATION') {
    return '估值';
  }
  if (type === 'VEST') {
    return '历史归属';
  }
  if (type === 'SHARE_ADJUSTMENT') {
    return '份额调整';
  }
  if (type === 'COST_ADJUSTMENT') {
    return '成本分配';
  }
  if (type === 'REVERSAL') {
    return '冲正';
  }
  return type;
}

export function assetClassLabel(cls: string): string {
  if (cls === 'STOCK') {
    return '股票';
  }
  if (cls === 'FUND') {
    return '基金';
  }
  if (cls === 'ETF') {
    return 'ETF';
  }
  if (cls === 'CASH') {
    return '现金';
  }
  if (cls === 'GOLD') {
    return '黄金';
  }
  if (cls === 'REAL_ESTATE') {
    return '房产';
  }
  if (cls === 'HUAWEI_STOCK') {
    return '华为股票';
  }
  return cls;
}

export function styleLabel(style: string): string {
  if (style === 'GROWTH') {
    return '成长';
  }
  if (style === 'VALUE') {
    return '价值';
  }
  if (style === 'BALANCED') {
    return '均衡';
  }
  if (style === 'QUANT') {
    return '量化';
  }
  if (style === 'SECTOR_THEME') {
    return '行业主题';
  }
  if (style === 'BROAD_INDEX') {
    return '宽基指数';
  }
  if (style === 'SECTOR_INDEX') {
    return '行业指数';
  }
  return style;
}

export function marketGroupLabel(group: string): string {
  if (group === 'DOMESTIC') {
    return '境内市场';
  }
  if (group === 'OFFSHORE') {
    return '境外市场';
  }
  return group;
}

export function accountTypeLabel(type: string): string {
  if (type === 'BROKERAGE') {
    return '证券账户';
  }
  if (type === 'BANK') {
    return '银行账户';
  }
  if (type === 'FUND') {
    return '基金账户';
  }
  if (type === 'PROPERTY') {
    return '不动产';
  }
  if (type === 'OTHER') {
    return '其他';
  }
  return type;
}

export function benchmarkLabel(symbol: string): string {
  if (symbol === 'sh000300') {
    return '沪深300';
  }
  if (symbol === 'sh000001') {
    return '上证指数';
  }
  if (symbol === 'sz399006') {
    return '创业板指';
  }
  if (symbol === 'sh000688') {
    return '科创50';
  }
  return symbol;
}

export function navSourceLabel(source: string): string {
  if (source === 'OFFICIAL') {
    return '官方净值';
  }
  if (source === 'ESTIMATE') {
    return '估算净值';
  }
  if (source === 'PENDING') {
    return '待确认';
  }
  return source;
}
