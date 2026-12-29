#!/usr/bin/env bash
# Offline update tests: no root, network, real crontab or service manager.
set -e
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp sb.sh "$work/sb"
source <(sed -n -e '/^core_auto_enabled(){/,/^if .*--auto-update-core/{ /^if .*--auto-update-core/!p; }' \
    -e '/^ensure_cron(){/,/^naive_cron(){/{ /^naive_cron(){/!p; }' \
    -e '/^core_auto_toggle() (/,/^upsbcroe(){/{ /^upsbcroe(){/!p; }' sb.sh |
    sed "s|/etc/s-box|$work|g; s|/usr/bin/sb|$work/sb|g")
cd "$work"
green(){ echo "$1"; }
sleep(){ :; }
uname(){ echo x86_64; }
systemctl(){
    case $1 in
        enable) return 0 ;;
        is-active) [[ ! -f stopped ]] ;;
        restart)
            ./sing-box version >> restarts
            [[ ! -f fail || $(./sing-box version) == "sing-box version 1.14.1" ]] ;;
        *) return 1 ;;
    esac
}
rc-service(){ systemctl "$2"; }
rc-update(){ :; }
crontab(){
    if [[ $1 == -l ]]; then cat cron; else cp "$1" cron; fi
}
curl(){
    local dest=${!#}
    case $dest in
        */release) cp release "$dest" ;;
        */core.tar.gz) cp archive "$dest" ;;
        *) return 1 ;;
    esac
}
printf '%s\n' '# existing job' '1 3 * * * echo renew # sb-naive-renew' > original
cp original cron
echo '{}' > sb.json
printf '#!/bin/bash\necho "sing-box version 1.14.1"\n' > sing-box
chmod +x sing-box
cp sing-box original-core
if core_auto_enabled; then exit 1; fi
core_auto_toggle
core_auto_enabled
grep -q '^0 4 \* \* 1 /bin/bash .*--auto-update-core' cron
touch stopped
core_auto_update
rm stopped

name=sing-box-1.14.2-linux-amd64
mkdir "$name"
cat > "$name/sing-box" <<'EOF'
#!/bin/bash
case $1 in
    version) echo "sing-box version 1.14.2" ;;
    check) [[ $2 == -c && $(cat "$3") == '{}' ]] ;;
    *) exit 1 ;;
esac
EOF
tar czf archive "$name/sing-box"
hash=$(sha256sum archive | cut -d' ' -f1)
cat > release <<EOF
{"tag_name":"v1.14.2","draft":false,"prerelease":false,"assets":[{"name":"$name.tar.gz","digest":"sha256:$hash"}]}
EOF
cp archive valid
echo tampered >> archive
if core_auto_update; then exit 1; fi
cmp sing-box original-core
mv valid archive
echo 'incompatible' > sb.json
if core_auto_update; then exit 1; fi
[[ ! -e restarts ]]
cmp sing-box original-core
echo '{}' > sb.json
touch fail
if core_auto_update; then exit 1; fi
cmp sing-box original-core
[[ $(wc -l < restarts) == 2 ]]
rm fail
core_auto_update
cmp sing-box "$name/sing-box"
rm archive
core_auto_update
sed -i 's/v1.14.2/v1.12.0/' release
core_auto_update
[[ $(wc -l < restarts) == 3 && $(cat sb.json) == '{}' ]]
core_auto_toggle
cmp original cron
rm release
core_auto_update
echo 'Core auto-update tests passed'
