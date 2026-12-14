import test from 'node:test'
import assert from 'node:assert/strict'
import {generateKeyPairSync,verify,randomUUID} from 'node:crypto'
import {plan,authorize,probe} from './apple.mjs'
const {privateKey,publicKey}=generateKeyPairSync('ec',{namedCurve:'prime256v1'})
const env={ASC_KEY_ID:'A'.repeat(10),ASC_ISSUER_ID:randomUUID(),ASC_APP_ID:'123',
  ASC_PRIVATE_KEY_B64:Buffer.from(privateKey.export({type:'pkcs8',format:'pem'})).toString('base64')}
const spec={shortName:'ktimeline',widget:true}
const app={type:'apps',id:'123',attributes:{bundleId:'com.kzg.ktimeline'}}
test('multiple independent apps',()=>{
  assert.deepEqual(plan('ktimeline',true).targets,[app.attributes.bundleId,app.attributes.bundleId+'.widget'])
  assert.deepEqual(plan('example',false).targets,['com.kzg.example'])
  for(const name of ['../','a b','widget.abc','A',''])assert.throws(()=>plan(name,false))
})
test('short lived Apple signature with read-only scope',()=>{
  const [a,b,c]=authorize(env,1000).split('.')
  assert.equal(verify('sha256',Buffer.from(a+'.'+b),{key:publicKey,dsaEncoding:'ieee-p1363'},Buffer.from(c,'base64url')),true)
  assert.deepEqual(JSON.parse(Buffer.from(b,'base64url')),{iss:env.ASC_ISSUER_ID,iat:990,exp:1300,aud:'appstoreconnect-v1',scope:['GET /v1/apps']})
})
for(const [status,result] of [[401,'API_AUTH_REJECTED'],[403,'API_PERMISSION_DENIED'],[429,'APPLE_RATE_LIMIT'],[503,'APPLE_REQUEST_FAILED']])
 test('HTTP '+status,async()=>assert.equal(await probe(spec,env,async()=>({status})),result))
for(const [data,id,expected] of [[[app],'123','API_OK_RECORD_MATCH'],[[],'123','API_OK_RECORD_NOT_VISIBLE'],
 [[app],'','API_OK_APP_ID_MISSING'],[[app],'99','API_OK_APP_ID_MISMATCH'],[[app,app],'123','APPLE_RESPONSE_INVALID'],
 [[{...app,attributes:{bundleId:'com.kzg.other'}}],'123','APPLE_RESPONSE_INVALID'],[{},'123','APPLE_RESPONSE_INVALID']])
 test(expected,async()=>assert.equal(await probe(spec,{...env,ASC_APP_ID:id},async(url,o)=>{
   assert.equal(url.origin,'https://api.appstoreconnect.apple.com')
   assert.equal(url.searchParams.get('filter[bundleId]'),app.attributes.bundleId)
   assert.equal(o.method,'GET')
   assert.equal(o.redirect,'error')
   return {status:200,json:async()=>({data})}
 }),expected))
test('credentials never sent on invalid input',async()=>{
  let called=false
  const fail=()=>{called=true}
  assert.equal(await probe(spec,{},fail),'API_CONFIGURATION_MISSING')
  assert.equal(await probe(spec,{...env,ASC_PRIVATE_KEY_B64:'?'},fail),'API_CONFIGURATION_INVALID')
  assert.equal(await probe({},env,fail),'PROJECT_INVALID')
  assert.equal(called,false)
})
test('transport errors never echo payload',async()=>assert.equal(await probe(spec,env,()=>{throw Error(env.ASC_PRIVATE_KEY_B64)}),'APPLE_CONNECTION_FAILED'))
