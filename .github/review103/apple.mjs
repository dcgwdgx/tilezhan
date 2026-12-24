import assert from 'node:assert/strict';
import {jwt, client} from './api.mjs';

const now = Math.floor(Date.now()/1000);
const token = jwt({alg:'ES256',kid:process.env.ASC_ID,typ:'JWT'},
  {iss:process.env.ASC_ISSUER,iat:now-15,exp:now+600,aud:'appstoreconnect-v1'},
  process.env.ASC_KEY);
const api = client('https://api.appstoreconnect.apple.com/v1/',token);
const app = '6778444002';
const version = '1.0.3';
const number = '293';
const appPath = 'apps/' + app;
const {data: record} = await api(appPath + '?fields[apps]=bundleId,primaryLocale');
assert.equal(record.attributes.bundleId,'com.tilezhan.app');
console.log('Apple',record.attributes);
const {data: versions} = await api(appPath + '/appStoreVersions?filter[platform]=IOS&limit=10');
for (const {attributes:v} of versions) {
  console.log('版本',v.versionString,v.appStoreState,v.appVersionState,v.releaseType);
}
const {data: reviews} = await api(appPath + '/reviewSubmissions?filter[platform]=IOS&limit=20');
console.log('送审状态',reviews.map(r=>r.attributes.state));
const {data: builds} = await api('builds?filter[app]='+app+'&filter[version]='+number+
  '&filter[preReleaseVersion.version]='+version+'&filter[preReleaseVersion.platform]=IOS');
for (const {attributes:b} of builds) {
  console.log('构建',version,b.version,b.processingState,'过期',b.expired,'非豁免加密',b.usesNonExemptEncryption);
}
const previous = versions.find(v=>v.attributes.versionString==='1.0.2');
if (previous) {
  const {data} = await api('appStoreVersions/'+previous.id+'/appStoreVersionLocalizations?fields[appStoreVersionLocalizations]=locale,description');
  console.log('上版语言与是否提到付费限制', data.map(d=>[d.attributes.locale,/subscription|per day|daily limit|premium|pro version/i.test(d.attributes.description)]));
}
