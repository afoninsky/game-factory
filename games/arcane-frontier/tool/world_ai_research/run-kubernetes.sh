#!/usr/bin/env bash
# Isolated research workload; does not use or modify any production game runtime.
set -euo pipefail
research_root="$(cd "$(dirname "$0")" && pwd)"
research_receipts="${1:?usage: run-kubernetes.sh absolute-evidence-directory}"
[[ "$research_receipts" = /* ]] || exit 2
mkdir -p "$research_receipts"
research_job="af-w2-ai-$(date -u +%Y%m%d%H%M%S)-$$"
research_namespace=games-factory
research_probe="${WORLD_AI_PROBE:-selection}"
[[ "$research_probe" == selection || "$research_probe" == tuples || "$research_probe" == controls ]] || exit 2
cleanup() {
  kubectl -n "$research_namespace" delete job "$research_job" --wait=true --timeout=45s > "$research_receipts/cleanup.log" 2>&1 || true
}
trap cleanup EXIT
python3 - "$research_root/pins.json" "$research_job" > "$research_receipts/job.json" <<'PY'
import json,sys
p=json.load(open(sys.argv[1]))
script='''set -eu
cd /work
date -u +%FT%TZ
curl --fail --location --retry 2 --max-time 180 -o runtime.tar.gz '{runtime_url}'
echo '{runtime_sha}  runtime.tar.gz' | sha256sum -c -
tar -xzf runtime.tar.gz
curl --fail --location --retry 2 --max-time 360 -o model.gguf '{model_url}'
echo '{model_sha}  model.gguf' | sha256sum -c -
runtime_dir=$(dirname "$(find /work -name llama-server -type f | head -1)")
export LD_LIBRARY_PATH="$runtime_dir"
"$runtime_dir/llama-server" --version
"$runtime_dir/llama-server" -m /work/model.gguf -c 2048 -t 2 -tb 2 -np 1 -ngl 0 --host 127.0.0.1 --port 8080 --jinja --chat-template-kwargs '{{"enable_thinking":false}}' > /work/server.log 2>&1 &
server_pid=$!
trap 'kill "$server_pid" 2>/dev/null || true' EXIT
touch /work/started
for tick in $(seq 1 1200); do
  if [ -f /work/finished ]; then cat /work/server.log; exit 0; fi
  kill -0 "$server_pid" || {{ cat /work/server.log; exit 1; }}
  sleep 1
done
cat /work/server.log
exit 1
'''.format(runtime_url=p['runtime']['url'],runtime_sha=p['runtime']['sha256'],model_url=p['model']['url'],model_sha=p['model']['sha256'])
job={'apiVersion':'batch/v1','kind':'Job','metadata':{'name':sys.argv[2],'namespace':'games-factory','labels':{'research':'arcane-world-w2-ai'}},'spec':{'backoffLimit':0,'activeDeadlineSeconds':1800,'ttlSecondsAfterFinished':300,'template':{'metadata':{'labels':{'app.kubernetes.io/name':'games-factory-runner','research':'arcane-world-w2-ai'}},'spec':{'restartPolicy':'Never','automountServiceAccountToken':False,'securityContext':{'runAsNonRoot':True,'runAsUser':10001,'runAsGroup':10001,'fsGroup':10001,'seccompProfile':{'type':'RuntimeDefault'}},'containers':[{'name':'research','image':p['container'],'command':['bash','-c',script],'env':[{'name':'TMPDIR','value':'/work'}],'resources':{'requests':{'cpu':'1','memory':'1536Mi','ephemeral-storage':'1500Mi'},'limits':{'cpu':'2','memory':'3Gi','ephemeral-storage':'2500Mi'}},'securityContext':{'allowPrivilegeEscalation':False,'privileged':False,'readOnlyRootFilesystem':True,'capabilities':{'drop':['ALL']}},'volumeMounts':[{'name':'work','mountPath':'/work'}]}],'volumes':[{'name':'work','emptyDir':{'sizeLimit':'2Gi'}}]}}}}
print(json.dumps(job,indent=2))
PY
kubectl create -f "$research_receipts/job.json"
printf '%s\n' "$research_job" > "$research_receipts/job-name.txt"
for research_tick in $(seq 1 90); do
  research_pod="$(kubectl -n "$research_namespace" get pods -l "job-name=$research_job" -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true)"
  if [[ -n "$research_pod" ]] && kubectl -n "$research_namespace" exec "$research_pod" -- test -f /work/started 2>/dev/null; then break; fi
  if [[ -n "$research_pod" ]] && [[ "$(kubectl -n "$research_namespace" get pod "$research_pod" -o jsonpath='{.status.phase}')" =~ ^(Failed|Succeeded)$ ]]; then
    kubectl -n "$research_namespace" logs "$research_pod" > "$research_receipts/bootstrap.log"
    exit 1
  fi
  sleep 5
done
kubectl -n "$research_namespace" get pod "$research_pod" -o json > "$research_receipts/pod.json"
kubectl -n "$research_namespace" logs "$research_pod" > "$research_receipts/bootstrap.log"
kubectl -n "$research_namespace" exec -i "$research_pod" -- bash -c 'cat > /work/experiment.py' < "$research_root/experiment.py"
kubectl -n "$research_namespace" exec -i "$research_pod" -- bash -c 'cat > /work/pins.json' < "$research_root/pins.json"
if [[ "$research_probe" == controls ]]; then
  kubectl -n "$research_namespace" exec -i "$research_pod" -- bash -c 'cat > /work/controls.py' < "$research_root/controls.py"
  kubectl -n "$research_namespace" exec "$research_pod" -- python3 /work/controls.py /work/results > "$research_receipts/experiment.log" 2>&1
elif [[ "$research_probe" == tuples ]]; then
  kubectl -n "$research_namespace" exec -i "$research_pod" -- bash -c 'cat > /work/tuples.py' < "$research_root/tuples.py"
  kubectl -n "$research_namespace" exec "$research_pod" -- python3 /work/tuples.py /work/results > "$research_receipts/experiment.log" 2>&1
else
  kubectl -n "$research_namespace" exec "$research_pod" -- python3 /work/experiment.py /work/results > "$research_receipts/experiment.log" 2>&1
fi
kubectl -n "$research_namespace" cp "$research_pod:/work/results/." "$research_receipts/" -c research
kubectl -n "$research_namespace" exec "$research_pod" -- cat /work/server.log > "$research_receipts/server.log"
kubectl -n "$research_namespace" exec "$research_pod" -- touch /work/finished
cat "$research_receipts/"*summary.json
