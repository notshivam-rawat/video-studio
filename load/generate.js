import http from 'k6/http';
import { check } from 'k6';
import encoding from 'k6/encoding';
import { Trend, Rate } from 'k6/metrics';
const latency = new Trend('generate_latency_ms', true);
const accepted = new Rate('generate_accepted');
export const options = {
  scenarios: { burst: { executor: 'per-vu-iterations', vus: 50, iterations: 1, maxDuration:'2m' } },
  thresholds: { generate_accepted: ['rate>0.9'] }
};
const base = __ENV.BASE_URL || 'http://api:8080';
const uuid = () => 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g,c=>{ const r=Math.random()*16|0; return (c==='x'?r:(r&3|8)).toString(16); });
export default function () {
  const user = 'load' + __VU;
  const headers = { Authorization: 'Basic ' + encoding.b64encode(user + ':' + __ENV.LOAD_PASSWORD) };
  const csrf = http.get(base+'/api/csrf',{headers});
  if (!check(csrf,{'CSRF 200':r=>r.status===200})) {accepted.add(false);return;}
  let info;
  try {info=csrf.json();} catch (_) {accepted.add(false);return;}
  headers['Idempotency-Key']=uuid();
  headers[info.headerName]=info.token;
  const result=http.post(base+'/api/generate',null,{headers});
  latency.add(result.timings.duration);
  accepted.add(check(result,{'HTTP 202 accepted':r=>r.status===202,'Job ID returned':r=>{try{return !!r.json().jobId;}catch(_){return false;}}}));
}
