import {updates,description} from './copy.mjs';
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

// 只允许为已验收的构建新建手动发布的审核项，绝不接管其他草稿。
if (process.env.SUBMIT_IOS === '1.0.3-293') {
  assert.equal(record.attributes.primaryLocale,'en-US');
  assert.equal(previous?.attributes.appVersionState,'READY_FOR_DISTRIBUTION');
  assert.ok(versions.every(v=>['1.0.0','1.0.1','1.0.2'].includes(v.attributes.versionString)));
  assert.ok(reviews.every(r=>r.attributes.state==='COMPLETE'));
  assert.equal(builds.length,1,'未找到唯一的 1.0.3 (293) 构建');
  const [build] = builds;
  assert.equal(build.attributes.version,number);
  assert.equal(build.attributes.processingState,'VALID');
  assert.equal(build.attributes.expired,false);
  assert.equal(build.attributes.usesNonExemptEncryption,false);
  const ref=(type,id)=>({data:{type,id}});
  const versionPath='appStoreVersions';
  const {data:created}=await api(versionPath,'POST',{data:{
    type:versionPath,attributes:{platform:'IOS',versionString:version,releaseType:'MANUAL'},
    relationships:{app:ref('apps',app),build:ref('builds',build.id)}
  }});
  const path=versionPath+'/'+created.id;
  assert.equal(created.attributes.releaseType,'MANUAL');
  console.log('Apple 创建版本',created.attributes.versionString,created.attributes.releaseType);
  const {data:locales}=await api(path+'/appStoreVersionLocalizations');
  assert.equal(locales.length,1);
  const [locale]=locales;
  assert.equal(locale.attributes.locale,'en-US');
  const terms='Terms of Use: https://tz.slxing.com/terms.html';
  assert.ok(locale.attributes.description?.includes(terms));
  const attrs={whatsNew:updates.en,description:description+'\n\n'+terms};
  await api(locale.type+'/'+locale.id,'PATCH',{data:{
    type:locale.type,id:locale.id,attributes:attrs
  }});
  const {data:copy}=await api(locale.type+'/'+locale.id);
  assert.ok(copy.attributes.whatsNew===attrs.whatsNew && copy.attributes.description===attrs.description);
  console.log('Apple 已验证 en-US 版本说明与训练权益');
  async function verify() {
    const {data:v}=await api(path+'?include=build');
    assert.equal(v.attributes.versionString,version);
    assert.equal(v.attributes.platform,'IOS');
    assert.equal(v.attributes.releaseType,'MANUAL');
    assert.equal(v.relationships.build.data.id,build.id);
    console.log('Apple 版本回执',version,number,v.attributes.appVersionState,v.attributes.releaseType);
    return v.attributes.appVersionState;
  }
  assert.equal(await verify(),'PREPARE_FOR_SUBMISSION');
  const {data:submission}=await api('reviewSubmissions','POST',{data:{
    type:'reviewSubmissions',attributes:{platform:'IOS'},relationships:{app:ref('apps',app)}
  }});
  await api('reviewSubmissionItems','POST',{data:{
    type:'reviewSubmissionItems',relationships:{
      reviewSubmission:ref('reviewSubmissions',submission.id),
      appStoreVersion:ref(versionPath,created.id)
    }
  }});
  const submissionPath='reviewSubmissions/'+submission.id;
  const {data:items}=await api(submissionPath+'/items?include=appStoreVersion');
  assert.equal(items.length,1);
  assert.equal(items[0].relationships.appStoreVersion.data.id,created.id);
  assert.equal(items[0].attributes.state,'READY_FOR_REVIEW');
  assert.ok(['PREPARE_FOR_SUBMISSION','READY_FOR_REVIEW'].includes(await verify()));
  const {data:sent}=await api(submissionPath,'PATCH',{data:{
    type:'reviewSubmissions',id:submission.id,attributes:{submitted:true}
  }});
  console.log('Apple 送审回执',sent.attributes.state,sent.attributes.submittedDate);
  const {data:receipt}=await api(submissionPath);
  console.log('Apple 审核核验',receipt.attributes.state,receipt.attributes.submittedDate);
  await verify();
  assert.ok(['WAITING_FOR_REVIEW','IN_REVIEW','COMPLETING','COMPLETE'].includes(receipt.attributes.state));
}
