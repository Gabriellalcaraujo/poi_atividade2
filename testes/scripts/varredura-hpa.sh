#!/usr/bin/env bash
# Roda na máquina local. Varredura de demanda: 3 aplicações x 2 políticas de HPA x 3 taxas.
# Uso: ./varredura-hpa.sh   (resultados em ~/resultados-poi/varredura-*)
VM="ssh -p 2226 ubuntu@150.165.85.77"
DIR=$(dirname "$0")
declare -A URL=( [cpu]="http://150.165.85.77:8026/cpu?n=50000" [mem]="http://150.165.85.77:8126/mem?mb=16" [io]="http://150.165.85.77:8226/io?kb=256" )
declare -A RATES=( [cpu]="5 10 15" [mem]="2 6 10" [io]="2 6 10" )
for app in cpu mem io; do
  for pol in 50 80; do
    for rate in ${RATES[$app]}; do
      nome="varredura-$app-hpa$pol-r$rate"
      $VM "cd ~/poi_atividade2; kubectl delete hpa --all >/dev/null 2>&1; kubectl scale deploy $app-app --replicas=1 >/dev/null; kubectl rollout status deploy $app-app --timeout=120s >/dev/null; sleep 20; kubectl apply -f autoscaling/hpa/$app-hpa-$pol.yaml >/dev/null; sleep 15"
      bash "$DIR/rodar-cenario.sh" "$nome" "$app-app" "${URL[$app]}" "$rate"
    done
  done
done
$VM "kubectl delete hpa --all; for a in cpu mem io; do kubectl scale deploy \$a-app --replicas=1; done"
python3 - <<'PY'
import json, csv, glob, os
os.chdir(os.path.expanduser('~/resultados-poi'))
out = open('varredura-resumo.csv', 'w')
out.write('app,politica,taxa,reqs,vazao,falhas_pct,avg_ms,p95_ms,p99_ms,replicas_max,cpu_pico_m,mem_pico_mi\n')
for f in sorted(glob.glob('varredura-*.json')):
    n = f[:-5]; _, app, pol, r = n.split('-')
    d = json.load(open(f)); k = list(csv.DictReader(open(n + '-k8s.csv')))
    reps = max(int(x['replicas_prontas'] or 0) for x in k); cpu = max(int(x['cpu_m']) for x in k); mem = max(int(x['mem_mi']) for x in k)
    out.write(f"{app},{pol[3:]},{r[1:]},{d['reqs']},{d['throughput']:.2f},{d['fail_rate']*100:.1f},{d['avg_ms']:.1f},{d['p95_ms']:.1f},{d['p99_ms']:.1f},{reps},{cpu},{mem}\n")
PY
cp ~/resultados-poi/varredura-* "$DIR/../resultados/" 2>/dev/null
echo FIM
