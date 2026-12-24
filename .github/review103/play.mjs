import {updates,description} from './copy.mjs';
import assert from 'node:assert/strict';
import {jwt, client} from './api.mjs';

const key = JSON.parse(process.env.PLAY_SA);
const now = Math.floor(Date.now()/1000);
const oauth = 'https://oauth2.googleapis.com/token';
const assertion = jwt({alg:'RS256',typ:'JWT'}, {
  iss:key.client_email,scope:'https://www.googleapis.com/auth/androidpublisher',
  aud:oauth,iat:now-15,exp:now+600
},key.private_key);
const auth = await fetch(oauth, {
  method:'POST',redirect:'error',signal:AbortSignal.timeout(20000),
  body:new URLSearchParams({grant_type:'urn:ietf:params:oauth:grant-type:jwt-bearer',assertion})
});
assert.ok(auth.ok,'Google OAuth HTTP '+auth.status);
const {access_token} = await auth.json();
assert.ok(access_token);
const api=client('https://androidpublisher.googleapis.com/androidpublisher/v3/applications/com.tilezhan.app/',access_token);
async function summary(track) {
  const {releases=[]} = await api('tracks/'+track+'/releases');
  const states = releases.map(r=>({
    codes:(r.activeArtifacts??[]).map(a=>a.versionCode),
    state:r.releaseLifecycleState?.replace('RELEASE_LIFECYCLE_STATE_','')
  }));
  console.log(track,JSON.stringify(states));
  return states;
}
const production=await summary('production');
const internal=await summary('internal');

// 用户已在 Play Console 确认开启自管式发布。仅提交指定 AAB，不取消其他审核。
if (process.env.SUBMIT_ANDROID === '1.0.3-31') {
  const code='31';
  assert.deepEqual(production,[{codes:[29],state:'PUBLISHED'}]);
  assert.deepEqual(internal,[{codes:[31],state:'PUBLISHED'}]);
  const edit=await api('edits','POST',{});
  const path='edits/'+edit.id;
  const track=path+'/tracks/production';
  const {bundles}=await api(path+'/bundles');
  const aab=bundles.find(b=>String(b.versionCode)===code);
  assert.equal(aab?.sha256?.toLowerCase(),'487ae80020039612ef1960bb3f1ef0d83d088b26390209da081e4a7a7f8ae728');
  console.log('Play AAB 31 SHA-256 匹配',aab.sha256);
  const current=await api(track);
  assert.equal(current.releases.length,1);
  assert.deepEqual(current.releases[0].versionCodes,['29']);
  assert.equal(current.releases[0].status,'completed');
  assert.ok(!current.releases[0].countryTargeting);
  const {listings}=await api(path+'/listings');
  const en=listings.find(l=>l.language==='en-US');
  console.log('Play 已有语言',listings.map(l=>l.language));
  assert.ok(en);
  const english=description+'\n\nLanguages: English, Français, Deutsch';
  if (en.fullDescription.includes('10 free puzzles every day') && en.fullDescription.includes('PRO FEATURES (Subscription)')) {
    const updated=await api(path+'/listings/en-US','PATCH',{fullDescription:english});
    assert.ok(updated.fullDescription===english && updated.title===en.title && updated.shortDescription===en.shortDescription);
    console.log('Play 已核对免费说明，标题及简短描述不变');
  }
  const releaseNotes=listings.flatMap(({language})=>{
    const text=updates[language.split('-')[0]];
    return text ? [{language,text}] : [];
  });
  const rel={name:'1.0.3 (31)',status:'completed',versionCodes:[code],releaseNotes};
  const draft=await api(track,'PUT',{track:'production',releases:[rel]});
  assert.equal(draft.track,'production');
  assert.equal(draft.releases.length,1);
  assert.deepEqual(draft.releases[0].versionCodes,[code]);
  assert.equal(draft.releases[0].status,'completed');
  await api(path+':validate','POST');
  console.log('Play 正式轨道变更校验通过');
  const receipt=await api(path+':commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW','POST');
  assert.equal(receipt.id,edit.id);
  console.log('Play 送审回执',rel.name);
  for(let i=0;i<5;i++) {
    const after=await summary('production');
    const found=after.find(r=>r.codes.includes(31));
    if(found){
      console.log('Play 审核核验',found.state);
      assert.ok(['IN_REVIEW','APPROVED_NOT_PUBLISHED'].includes(found.state));
      break;
    }
    assert.ok(i<4,'等待商店状态同步，请勿重复提交');
    await new Promise(resolve=>setTimeout(resolve,4000));
  }
}
