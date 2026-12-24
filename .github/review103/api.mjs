import { sign } from 'node:crypto';

export function jwt(header, claims, key) {
  const encode = value => Buffer.from(JSON.stringify(value)).toString('base64url');
  const data = encode(header) + '.' + encode(claims);
  return data + '.' + sign('sha256', Buffer.from(data),
    {key, dsaEncoding: 'ieee-p1363'}).toString('base64url');
}

// 不记录认证材料、响应正文或联系人信息。只允许访问商店的固定接口。
export function client(base, token) {
  return async function api(path, method = 'GET', body) {
    const res = await fetch(base + path, {
      method, redirect: 'error', signal: AbortSignal.timeout(60000),
      headers: {Authorization: 'Bearer ' + token, 'Content-Type': 'application/json'},
      body: body && JSON.stringify(body),
    });
    const json = res.status === 204 ? {} : await res.json();
    if (!res.ok) {
      // 409 等错误的实际阻断原因在嵌套字段里，仅保留错误码、字段与脱敏后的类型。
      function explain(e) {
        const nested=Object.values(e.meta?.associatedErrors??{}).flat().filter(Boolean);
        const topics=String(e.detail??'').match(/copyright|screenshots?|privacy|rating|content rights|review detail|contact|age range|compliance|export|agreement|build|localization|description|category|support url|advertising|device|state|account|missing|not eligible|incomplete|apple developer|trader|metadata|phone|address|app information|app name|authentication|terms|license|notes|encryption|policy|version|pricing|permissions|dsa|idfa|routing|ipad|iphone/ig);
        return [e.code,e.source?.pointer,e.source?.parameter,topics,nested.map(explain)];
      }
      const codes = json.errors?.map(explain)
        ?? [json.error?.status, json.error?.errors?.[0]?.reason];
      throw new Error(method + ' ' + path.split('?')[0] + ' ' + res.status + ' ' + JSON.stringify(codes));
    }
    return json;
  };
}
