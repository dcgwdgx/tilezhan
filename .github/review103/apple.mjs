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


// 仅续接此次创建的 1.0.3 手动发布草稿，保留已存在的信息和审核项。
if (process.env.SUBMIT_IOS === '1.0.3-293') {
  const created=versions.find(v=>v.attributes.versionString===version);
  const versionPath='appStoreVersions';
  const path=versionPath+'/'+created.id;
  const ref=(type,id)=>({data:{type,id}});
  const [build]=builds;
  assert.equal(builds.length,1);
  assert.equal(build.attributes.processingState,'VALID');
  assert.equal(build.attributes.version,number);
  assert.equal(build.attributes.expired,false);
  assert.equal(build.attributes.usesNonExemptEncryption,false);
  assert.equal(created.attributes.releaseType,'MANUAL');
  assert.equal(previous.attributes.appVersionState,'READY_FOR_DISTRIBUTION');
  const {data:locales}=await api(path+'/appStoreVersionLocalizations');
  assert.equal(locales.length,1);
  const [locale]=locales;
  assert.equal(locale.attributes.locale,'en-US');
  assert.ok(locale.attributes.whatsNew===updates.en && locale.attributes.description.startsWith(description));
  const {data:sets}=await api('appStoreVersionLocalizations/'+locale.id+'/appScreenshotSets?include=appScreenshots');
  console.log('Apple 截图数量',sets.map(s=>[s.attributes.screenshotDisplayType,s.relationships.appScreenshots.data.length]));
  const active=reviews.filter(r=>r.attributes.state!=='COMPLETE');
  assert.equal(active.length,1);
  const [submission]=active;
  const submissionPath='reviewSubmissions/'+submission.id;
  const itemPath=submissionPath+'/items?include=appStoreVersion';
  async function verify() {
    const {data:v}=await api(path+'?include=build');
    assert.equal(v.attributes.versionString,version);
    assert.equal(v.attributes.platform,'IOS');
    assert.equal(v.attributes.releaseType,'MANUAL');
    assert.equal(v.relationships.build.data.id,build.id);
    console.log('Apple 版本回执',version,number,v.attributes.appVersionState,v.attributes.releaseType);
    return v.attributes.appVersionState;
  }
  const currentState=await verify();
  if(['IN_REVIEW','WAITING_FOR_REVIEW','PENDING_DEVELOPER_RELEASE'].includes(currentState)) {
    console.log('Apple 已送审，跳过重复提交');
    process.exit(0);
  }
  assert.equal(submission.attributes.state,'READY_FOR_REVIEW');
  assert.ok(['PREPARE_FOR_SUBMISSION','READY_FOR_REVIEW'].includes(currentState));
  const {data:existing}=await api(itemPath);
  assert.ok(!existing.length || (existing.length===1 && existing[0].relationships.appStoreVersion?.data?.id===created.id));
  if(!created.attributes.copyright && previous.attributes.copyright){
    await api(path,'PATCH',{data:{type:versionPath,id:created.id,attributes:{copyright:previous.attributes.copyright}}});
    console.log('Apple 延续上版版权字段');
  }
  const {data:reviewInfo}=await api(path+'?include=appStoreReviewDetail&fields[appStoreReviewDetails]=demoAccountRequired');
  console.log('Apple 既有审核信息',Boolean(reviewInfo.relationships.appStoreReviewDetail?.data));
  // 只补本次送审缺失的社交媒体字段，不改已填答案或在售版本。
  // 客户端只展示成绩排行、调用系统分享；没有供用户分发、推荐、评论内容的信息流。
  const {data:infos}=await api(appPath+'/appInfos?fields[appInfos]=state,appStoreState');
  console.log('Apple 应用资料状态',infos.map(i=>[i.attributes.state,i.attributes.appStoreState]));
  const editable=infos.filter(i=>[i.attributes.state,i.attributes.appStoreState].includes('PREPARE_FOR_SUBMISSION'));
  assert.equal(editable.length,1);
  const ratingPath='appInfos/'+editable[0].id+'/ageRatingDeclaration?fields[ageRatingDeclarations]=socialMedia';
  const {data:rating}=await api(ratingPath);
  assert.equal(rating.type,'ageRatingDeclarations');
  assert.ok(rating.attributes.socialMedia==null||rating.attributes.socialMedia===false);
  if (rating.attributes.socialMedia==null) {
    await api(rating.type+'/'+rating.id,'PATCH',{data:{
      type:rating.type,id:rating.id,attributes:{socialMedia:false}
    }});
  }
  const {data:confirmed}=await api(ratingPath);
  assert.equal(confirmed.id,rating.id);
  assert.equal(confirmed.attributes.socialMedia,false);
  console.log('Apple 已核实草稿 socialMedia=false');
  if(!existing.length) {
    await api('reviewSubmissionItems','POST',{data:{
      type:'reviewSubmissionItems',relationships:{
        reviewSubmission:ref('reviewSubmissions',submission.id),
        appStoreVersion:ref(versionPath,created.id)
      }
    }});
  }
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
