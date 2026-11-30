/** 生产 API 基址。登录页可以改成其他服务器，改动只存在本机首选项。 */
export const DEFAULT_API_BASE_URL: string = 'https://www.huayanpei.com';

/** GET /api/transactions 单页上限。服务端允许 1–200。 */
export const TX_PAGE_LIMIT: number = 50;

export function normalizeBaseUrl(input: string): string | null {
  let url = input.trim();
  while (url.endsWith('/')) {
    url = url.substring(0, url.length - 1);
  }
  if (url.length === 0 || url.indexOf(' ') >= 0) {
    return null;
  }
  const lower = url.toLowerCase();
  const https = lower.indexOf('https://') === 0;
  const http = lower.indexOf('http://') === 0;
  if (!https && !http) {
    return null;
  }
  const schemeEnd = url.indexOf('://');
  const rest = url.substring(schemeEnd + 3);
  if (rest.length === 0 || rest.indexOf('@') >= 0 || rest.indexOf('/') === 0) {
    return null;
  }
  return url;
}

export function joinApi(baseUrl: string, pathAndQuery: string): string {
  let base = baseUrl.trim();
  while (base.endsWith('/')) {
    base = base.substring(0, base.length - 1);
  }
  if (pathAndQuery.indexOf('/') === 0) {
    return base + pathAndQuery;
  }
  return base + '/' + pathAndQuery;
}
