#!/usr/bin/env bash
# Offline test. Requires sing-box 1.14 with Naive outbound, jq, openssl and PyYAML.
set -e
cd "$(dirname "$0")/.."
loopback="$PWD/tests/naive-loopback.py"
work=$(mktemp -d)
trap 'if [[ -n $pid ]]; then kill "$pid" 2>/dev/null || :; fi; rm -rf -- "$work"' EXIT
pid=
ln -s "$(command -v sing-box)" "$work/sing-box"
cat > "$work/acme-stub" <<'EOF'
set -e
echo "$*" >> acme-args
case $3 in
    --issue) [[ $4 == --server && $5 == letsencrypt && $6 == --standalone && $8 == proxy.example.com &&
                $9 == --keylength && ${10} == ec-384 ]] ;;
    --install-cert)
        [[ $6 == --ecc && $7 == --fullchain-file && $9 == --key-file ]]
        cp cert.pem "$8"
        cp private.key "${10}"
        ;;
    *) exit 1 ;;
esac
EOF
hash=$(sha256sum "$work/acme-stub" | cut -d' ' -f1)
# Load functions only. Never run the root installer or touch the host's services.
source <(sed -n -e '/^inssbjsonser(){/,/^sbservice(){/{ /^sbservice(){/!p; }' \
    -e '/^result_vl_vm_hy_tu(){/,/^cfargo_ym(){/{ /^cfargo_ym(){/!p; }' \
    -e '/^sbshare(){/,/^clash_sb_share(){/{ /^clash_sb_share(){/!p; }' sb.sh |
    sed "s|/etc/s-box|$work|g; s|/root/ygkkkca|$work/ca|g; s/local hash=.*/local hash=$hash/")
cd "$work"
sbactive(){ :; }
readp(){ read -r "$2"; }
blue(){ :; }
green(){ :; }
yellow(){ :; }
white(){ :; }
red(){ echo "$1" >&2; }
sleep(){ :; }
qrencode(){ :; }
ps(){ :; }
iptables(){ :; }
socat(){ :; }
systemctl(){ :; }
rc-update(){ :; }
rc-service(){ :; }
restartsb(){ [[ -z $restart_failure ]]; }
ss(){
    if [[ $* == *-lunp* ]]; then command ss "$@"
    elif [[ $* == *:443 && ( $busy == tcp && $* == *-ltn* || $busy == udp && $* == *-lun* ) ]]; then echo busy
    fi
}
curl(){ cp acme-stub "${!#}"; }
eval "$(declare -f naive_healthy | sed '1s/naive_healthy/test_handshake/')"
naive_healthy(){ :; }
crontab(){
    case $1 in
        -l) cat cron ;;
        -) cat > cron ;;
        *) cp "$1" cron ;;
    esac
}
echo '# unrelated' > cron
hostname=test
sbnh=1.14
uuid=$(sing-box generate uuid)
keys=$(sing-box generate reality-keypair)
private_key=$(awk '/PrivateKey/{print $2}' <<< "$keys")
awk '/PublicKey/{print $2}' <<< "$keys" > public.key
short_id=abcdef12
pvk=$(sing-box generate wg-keypair | awk '/PrivateKey/{print $2}')
res='[0,0,0]' v6=2606:4700:110::1 endip=192.0.2.1 ipv=prefer_ipv4
port_vl_re=12001 port_vm_ws=12002 port_tu=12003 port_hy2=12004 port_an=12005
ym_vl_re=example.com ym_vm_ws=example.com tlsyn=false
echo 192.0.2.1 > server_ip.log
cp server_ip.log server_ipcl.log
for proto in vmess_ws hy2 tuic an; do
    printf -v "certificatec_$proto" '%s' "$work/cert.pem"
    printf -v "certificatep_$proto" '%s' "$work/private.key"
done
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 30 \
    -subj '/CN=proxy.example.com' -addext 'subjectAltName=DNS:proxy.example.com' \
    -keyout private.key -out cert.pem 2>/dev/null
inssbjsonser
cp sb10.json old10
cp sb11.json old11
export SSL_CERT_FILE="$work/cert.pem"

if naive_menu <<< 'bad/host'; then exit 1; fi
if naive_menu <<< 'bad.example.com'; then exit 1; fi
cmp old11 sb.json
busy=udp
naive_menu <<< 'Proxy.Example.com'
port=$(jq '.inbounds[-1].listen_port' sb.json)
[[ $port -ge 10000 && $port -le 65535 ]]
for n in 10 11; do
    [[ $(wc -l < "old$n") == $(wc -l < "sb$n.json") ]]
    jq -e '.inbounds[-1].tag=="naive-sb" and .inbounds[-1].network==null and .inbounds[-1].users[0].password==.inbounds[0].users[0].uuid' "sb$n.json"
done
grep -qx "naive+https://naive:$uuid@proxy.example.com:$port" jhsub.txt
grep -qx "naive+quic://naive:$uuid@proxy.example.com:$port" jhsub.txt
jq -e '[.outbounds[] | select(.type=="naive") | [.tag,.quic]] == [["naive-h2-test",false],["naive-h3-test",true]] and
    all(.outbounds[] | select(.type=="selector" or .type=="urltest"); .outbounds | contains(["naive-h2-test","naive-h3-test"]))' sbox.json
sing-box check -c sbox.json
# Exercise the generated TLS listener on loopback only.
jq '{inbounds:[.inbounds[-1] | .listen="::1"]}' sb.json > local.json
sing-box run -c local.json >server.log 2>&1 &
pid=$!
for i in {1..20}; do
    test_handshake proxy.example.com "$port" both && break
    command sleep 0.25
done
test_handshake proxy.example.com "$port" both || { cat server.log; command ss -lunp; exit 1; }
if test_handshake wrong.example.com "$port" both; then exit 1; fi
python3 "$loopback" || { cat server.log; exit 1; }
kill "$pid"
wait "$pid" || :
pid=
python3 - <<'PY'
import yaml
data = yaml.safe_load(open('clmi.yaml'))
nodes = {p['name']: p['protocol'] for p in data['proxies'] if p['type']=='naive'}
assert nodes == {'naive-h2-test': 'https', 'naive-h3-test': 'quic'}
assert all(nodes.keys() <= set(g['proxies']) for g in data['proxy-groups'])
PY
if naive_menu <<< $'2\n443'; then exit 1; fi
busy=tcp
if naive_menu <<< $'2\n443'; then exit 1; fi
busy=
if naive_menu <<< $'2\n80'; then exit 1; fi
if naive_menu <<< $'1\nbad.example.com'; then exit 1; fi
grep -q -- '--renew -d proxy.example.com --ecc' cron
naive_menu <<< $'2\n443'
naive_menu <<< $'5\n2'
jq -e '.inbounds[-1].network=="tcp"' sb.json
grep -q '^naive+https://' jhsub.txt
if grep -qE 'naive-h3-|naive\+quic://' jhsub.txt clmi.yaml sbox.json; then exit 1; fi
busy=udp
if naive_menu <<< $'5\n1'; then exit 1; fi
busy=
naive_menu <<< $'5\n3'
jq -e '.inbounds[-1].network=="udp"' sb.json
grep -q '^naive+quic://' jhsub.txt
if grep -qE 'naive-h2-|naive\+https://' jhsub.txt clmi.yaml sbox.json; then exit 1; fi
naive_menu <<< $'5\n1'
[[ $(grep -c '^naive+' jhsub.txt) == 2 ]]
sing-box check -c sbox.json
[[ $(grep -c -- '--install-cert' acme-args) == 1 ]]
[[ $(grep -c 'sb-naive-renew' cron) == 1 ]]
jq -e '.inbounds[-1].listen_port==443' sb.json
cp cron expected
restart_failure=1
if naive_menu <<< 3; then exit 1; fi
cmp cron expected
cmp sb.json sb11.json
jq -e '.inbounds[-1].listen_port==443' sb.json
restart_failure=
naive_menu <<< 3
cmp old10 sb10.json
cmp old11 sb11.json
cmp old11 sb.json
[[ $(cat cron) == '# unrelated' ]]
if grep -q naive jhsub.txt sbox.json clmi.yaml; then exit 1; fi
echo 'NaiveProxy tests passed'
