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
