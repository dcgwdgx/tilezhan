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
      const codes = json.errors?.map(e => [e.code, e.source?.pointer, e.source?.parameter])
        ?? [json.error?.status, json.error?.errors?.[0]?.reason];
      throw new Error(method + ' ' + path.split('?')[0] + ' ' + res.status + ' ' + JSON.stringify(codes));
    }
    return json;
  };
}
