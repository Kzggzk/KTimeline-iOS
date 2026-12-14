import {createPrivateKey,sign} from 'node:crypto'
import {pathToFileURL} from 'node:url'
import {readFileSync} from 'node:fs'

export function plan(shortName, widget) {
  if (!/^[a-z][a-z0-9]{1,39}$/.test(shortName) || typeof widget !== 'boolean') throw Error()
  const bundle='com.kzg.'+shortName
  return {bundle,targets:widget?[bundle,bundle+'.widget']:[bundle]}
}
export function authorize(env, now=Math.floor(Date.now()/1000)) {
  const {ASC_KEY_ID:kid,ASC_ISSUER_ID:iss,ASC_PRIVATE_KEY_B64:encoded}=env
  if(!/^[A-Z0-9]{10}$/.test(kid??'') || !/^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/i.test(iss??'')) throw Error()
  const raw=Buffer.from(encoded,'base64')
  if(raw.toString('base64')!==encoded.trim()) throw Error()
  let key
  try { key=createPrivateKey(raw) } finally {raw.fill(0)}
  if(key.asymmetricKeyType!=='ec'||key.asymmetricKeyDetails.namedCurve!=='prime256v1') throw Error()
  const b64=o=>Buffer.from(JSON.stringify(o)).toString('base64url')
  const header=b64({alg:'ES256',kid,typ:'JWT'})
  const body=b64({iss,iat:now-10,exp:now+300,aud:'appstoreconnect-v1',scope:['GET /v1/apps']})
  const data=header+'.'+body
  return data+'.'+sign('sha256',Buffer.from(data),{key,dsaEncoding:'ieee-p1363'}).toString('base64url')
}
export async function probe(spec, env, send=fetch) {
  let app, bearer
  try {app=plan(spec.shortName,spec.widget)} catch {return 'PROJECT_INVALID'}
  if(!env.ASC_KEY_ID||!env.ASC_ISSUER_ID||!env.ASC_PRIVATE_KEY_B64) return 'API_CONFIGURATION_MISSING'
  try {bearer=authorize(env)} catch {return 'API_CONFIGURATION_INVALID'}
  const url=new URL('https://api.appstoreconnect.apple.com/v1/apps')
  url.searchParams.set('filter[bundleId]',app.bundle)
  url.searchParams.set('limit','2')
  try {
    const response=await send(url,{method:'GET',redirect:'error',signal:AbortSignal.timeout(15000),
      headers:{Authorization:'Bearer '+bearer,Accept:'application/json'}})
    if(response.status!==200) return ({401:'API_AUTH_REJECTED',403:'API_PERMISSION_DENIED',
      429:'APPLE_RATE_LIMIT'})[response.status]??'APPLE_REQUEST_FAILED'
    const {data}=await response.json()
    if(!Array.isArray(data))return 'APPLE_RESPONSE_INVALID'
    if(!data.length)return 'API_OK_RECORD_NOT_VISIBLE'
    if(data.length!==1 || data[0]?.attributes?.bundleId!==app.bundle || data[0]?.type!=='apps'
      || !/^[1-9][0-9]+$/.test(data[0]?.id??''))return 'APPLE_RESPONSE_INVALID'
    if(!env.ASC_APP_ID)return 'API_OK_APP_ID_MISSING'
    if(data[0].id!==env.ASC_APP_ID)return 'API_OK_APP_ID_MISMATCH'
    return 'API_OK_RECORD_MATCH'
  } catch {return 'APPLE_CONNECTION_FAILED'}
}
if(process.argv[1] && import.meta.url===pathToFileURL(process.argv[1]).href){
  let result='PROJECT_INVALID'
  try {result=await probe(JSON.parse(readFileSync(new URL('./app.json',import.meta.url))),process.env)}catch{}
  console.log(result)
  if(result!=='API_OK_RECORD_MATCH')process.exitCode=1
}
