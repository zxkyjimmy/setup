#!/bin/sh

force_install=false

usage() {
	cat >&2 <<EOF
Usage: $0 [options]
	-f               Force install (skip the pre-install check & remove existing installation)
	-d/--diagnosis   Run diagnosis
	-h               Show this usage and exit
EOF
}

diagnosis() {
#!/bin/sh

test $(id -u) -eq 0 || { echo >&2 "Please run as root"; exit 1; }

all_processes=false
tmp_files=false
timeout=10

usage() {
    cat <<EOF
Usage: $0 [options]
Options:

--all-processes                      Collect metadata of all processes
--tmp-files                          Collect metadata of some tmp files
--timeout-seconds SECONDS            Specify a timeout in seconds for time-consuming commands (use 0 to disable timeout, default is 10)
--test-installer /path/to/installer  Specify the path to an installer script that failed previously to collect related logs and artifacts
--dump-agent-process                 Dump agent process memory (might consume a lot of system memory, use with caution)
--all                                Collect all available metadata
EOF
}

dump_agent_process=false
while [ $# -gt 0 ]; do
    case "$1" in
        -h|--help)
            usage; exit;;
        --all-processes)
            all_processes=true
            ;;
        --tmp-files)
            tmp_files=true
            ;;
        --timeout-seconds)
            timeout="$2"
            shift
            ;;
        --test-installer)
            installer="$2"
            [ -x "$installer" ] || { echo >&2 "ERROR: The installer script is not executable: $installer"; echo >&2 "Please run 'chmod +x $installer' and try to install again."; exit 1; }
            [ "$(uname)" = Linux ] || { echo >&2 "ERROR: --test-installer is only supported in Linux"; exit 1; }
            shift
            ;;
        --dump-agent-process)
            dump_agent_process=true
            ;;
        --all)
            all_processes=true
            tmp_files=true
            ;;
        *)
            usage; exit;;
    esac
    shift
done

if [ "$timeout" -gt 0 ] && command -v timeout >/dev/null 2>&1; then
    timeout="timeout $timeout"
else
    timeout=''
fi

set -x

d=$(mktemp -d)

cleanup() {
    rm -rf "${d}"
}
trap cleanup EXIT

mkdir -p "${d}/installer"

for path in /tmp/cydroned $HOME/cydroned; do
    [ -f "$path" ] || continue
    file "$path" >> "$d/potential_cydroned_paths.txt"
    stat "$path" >> "$d/potential_cydroned_paths.txt"
    md5sum "$path" >> "$d/potential_cydroned_paths.txt"
done

[ -f "$installer" ] && {
    cp -a "$installer" "$d/installer/installer.sh"
    echo "$installer" > "$d/installer/installer_path.txt"
    file "$installer" > "$d/installer/magic.txt"
    head -n1 "$installer" 2>/dev/null | grep -q '^#!/bin/' && grep -q cydroned "$installer" && {
        # try to execute the installer script and try to capture the core dump, if any
        old_limit="$(ulimit -c)"
        ulimit -c unlimited
        old_pattern="$(cat /proc/sys/kernel/core_pattern)"
        echo "$d/installer/core.%e.%p" > /proc/sys/kernel/core_pattern
        case "$installer" in
            [a-zA-Z0-9_]*) installer="./$installer";;
        esac
        "$installer" >"$d/installer/installer.output" 2>&1
        ulimit -c "$old_limit"
        [ -n "$old_pattern" ] && echo "$old_pattern" > /proc/sys/kernel/core_pattern
    }
}

mkdir -p "${d}/volatile/proc"
cd "${d}"

uname -a > uname
test -f /usr/local/bin/cydroned && {
    /usr/local/bin/cydroned -id > id
    /usr/local/bin/cydroned -version > cydroned-version
}

cd volatile
$dump_agent_process && {
    pid=$(pgrep cydroned|head -n1)
    [ -n "$pid" ] && gcore -o cydroned-$pid.core $pid >cydroned-$pid.core.out 2>cydroned-$pid.core.err
}
[ -f /etc/cydroned/config ] && {
    # check connection to Xensor
    xensor_url="$(egrep -o '"TargetURL":"[^"]+"' /etc/cydroned/config|cut -d '"' -f4)"
    [ -n "$xensor_url" ] && {
        # check if Xensor is reachable
        $timeout wget -O- --no-check-certificate  "$xensor_url/v1/system/echo" >wget-xensor 2>wget-xensor.err
        $timeout curl -vvv -k "$xensor_url/v1/system/echo" >curl-xensor 2>curl-xensor.err
    }
}
[ -f /var/lib/cydroned/loader ] && {
    $timeout stat /var/lib/cydroned/loader > loader.stat
    [ -x /var/lib/cydroned/loader ] && {
        echo 'import atexit,base64,binascii,calendar,codecs,collections,contextlib,copy,ctypes,datetime,errno,fnmatch,functools,glob,gzip,hashlib,inspect,io,itertools,json,logging,mmap,multiprocessing,operator,os.path,pipes,platform,pwd,re,resource,shlex,signal,socket,stat,string,struct,subprocess,sys,tempfile,time,traceback,uuid,zlib; print(list(g for g in globals() if not g.startswith("_")))' | $timeout /var/lib/cydroned/loader - >loader.out 2>loader.err
        echo $? > loader.exit
    } || touch loader-not-executable
} || touch loader-not-found
python -V > python-version
which python > python-which
python3 -V > python3-version
which python3 > python3-which
$timeout ifconfig>ifconfig 2>ifconfig.err
$timeout ip addr>ip-addr 2>ip-addr.err
$timeout hostname>hostname
$timeout hostnamectl>hostnamectl
$timeout ps -elf>ps
$timeout ps aux k-pcpu>ps.sorted-by-cpu
$timeout service cydroned status>service-status 2>service-status.err
$timeout systemctl status cydroned>systemd-status 2>systemd-status.err
$timeout status cydroned>upstart-status 2>upstart-status.err
$timeout uptime>uptime
$timeout dmesg>dmesg
$timeout free -m>free
$timeout df -h>df-h
$timeout df -i>df-i
$timeout du -sh /var/lib/cydroned /var/log/cydroned > du-cydroned 2>du-cydroned.err
$timeout ls -alhR /var/lib/cydroned /var/log/cydroned /usr/local/bin/cydroned* > ls-cydroned 2>ls-cydroned.err
$timeout md5sum /var/lib/cydroned/* /usr/local/bin/cydroned* > md5sums 2>md5sums.err
$timeout file /var/lib/cydroned/* /usr/local/bin/cydroned* > magics 2>magics.err
# du -sh /tmp>du-tmp 2>du-tmp.err
$timeout sestatus>sestatus 2>sestatus.err
$timeout aa-status>aa-status 2>aa-status.err
$timeout iotop -b -n3 > iotop 2>iotop.err
cat /sys/kernel/debug/tracing/kprobe_events > kprobe_events 2>kprobe_events.err
$timeout lsmod >lsmod 2>lsmod.err
cat /proc/mounts >mounts
$timeout iptables -nvL >iptables-nvL 2>iptables-nvL.err
$timeout nft list ruleset >nft-list-ruleset 2>nft-list-ruleset.err
$timeout pfctl -sr >pfctl-sr 2>pfctl-sr.err
$timeout ss -tulpan >ss-tulpan 2>ss-tulpan.err
$timeout netstat -tulpan >netstat-tulpan 2>netstat-tulpan.err
$timeout netstat -anv >netstat-anv 2>netstat-anv.err

cd proc
pid="$(pgrep cydroned|head -n1)"
test -n "${pid}" && {
    ps -o "%cpu,%mem" -p $pid>agent-cpu-mem
    $timeout pidstat -ru -p $pid>agent-pidstat
    $timeout lsof -p $pid>agent-lsof
    echo "${pid}">cydroned.pid
} || {
    touch cydroned-not-running
}

cat /proc/meminfo>meminfo
cat /proc/cpuinfo>cpuinfo

_collect_pids() {
    $all_processes && {
        ps -eo pid | sed 1d
    } || {
        pgrep cydroned
        pgrep -f /var/lib/cydroned/loader
    }
}

for pid in $(_collect_pids); do
    mkdir -p $pid
    ls -al /proc/$pid>$pid/ls-al
    ls -al /proc/$pid/fd>$pid/fd
    for name in autogroup auxv cmdline comm cgroup cpuset environ gid_map io loginuid maps mountinfo mounts mountstats numa_maps sessionid sched schedstat stack stat statm status syscall smaps timers uid_map wchan; do
        cp -a /proc/$pid/$name $pid/$name
    done
    $timeout lsof -p $pid>$pid/lsof
    limit=100
    for f in /proc/$pid/fd/*; do [ $limit -eq 0 ] && break; limit=$(expr $limit - 1); rf="$(readlink $f)"; echo "$rf" |grep ^/ >/dev/null 2>&1 && { file "$rf">>$pid/fd-files; ls -al "$rf">>$pid/fd-files; (stat "$rf";echo)>>$pid/fd-files; }; done
done

$tmp_files && {
    mkdir -p "$d/var" "$d/dev"
    for tmpdir in /tmp /var/tmp /dev/shm; do
        find "$tmpdir" -type f | head -n 1024 | while read f; do
            file $f
            ls -l $f
        done > "$d/$tmpdir"
    done
}

out=$(mktemp)

cd "${d}"

tar -zcf "${out}" \
    . \
    /lib/systemd/system/cydroned* \
    /usr/lib/systemd/system/cydroned* \
    /etc/host* \
    /etc/systemd/system/cydroned* \
    /etc/rc* \
    /etc/cron* \
    /etc/*release \
    /etc/issue \
    /etc/cydroned \
    /etc/init.d/cydroned \
    /etc/cron.d/cydroned \
    /etc/selinux \
    /etc/apparmor \
    /var/log/messages* \
    /var/log/syslog* \
    /var/log/kern.log* \
    /var/log/cydrone* \
    /var/log/dmesg \
    /var/log/auth.log* \
    /var/log/audit \
    /var/lib/cydroned/r \
    /var/lib/cydroned/s \
    /var/crash/*cydroned* \
    /var/lib/apport/coredump/*cydroned* \
    /tmp/*core*cydroned* \
    /tmp/*cydroned*core* \
    /var/log/secure* 2>/dev/null

set +x
echo >&2 "Please send '${out}' to CyCraft"
}

while [ $# -gt 0 ]; do
	case "$1" in
		-f)
			force_install=true
			;;
		-h)
			usage
			exit 0
			;;
		-d|--diagnosis)
			diagnosis
			exit 0
			;;
		*)
			usage
			exit 1
			;;
	esac
	shift
done

$force_install || {
[ -f /usr/local/bin/cydroned ] && { echo >&2 "Already installed (/usr/local/bin/cydroned exists)"; exit 3; }
[ -d /etc/cydroned ] && { echo >&2 "Already installed (/etc/cydroned exists)"; exit 4; }
for svcfile in /lib/systemd/system/cydroned.service /etc/init/cydroned.conf /etc/init.d/cydroned; do
	[ -f "$svcfile" ] && { echo >&2 "Already installed ($svcfile exists)"; exit 5; }
done
[ -d /var/lib/cydroned ] && { echo >&2 "Already installed (/var/lib/cydroned exists)"; exit 6; }
#!/bin/sh

VERSION=8.44.4

white='\033[0m'
red='\033[91m'
yellow='\033[93m'
green='\033[92m'
blue='\033[94m'
purple='\033[95m'
cyan='\033[96m'

write_report_to_file=false
scanner_compat=0
agent_compat=0
check_python=false

die() {
    error "$1"
    exit 1
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --no-color) white='';red='';yellow='';green='';blue='';purple='';cyan='';;
        --check-python) check_python=true;;
    esac
    shift
done

# Log output
output=''

# Constants
NOT_COMPAT=-1000
MISSING_OK=0

PROCFS_COMPAT=0
PROCFS_NOT_COMPAT=$NOT_COMPAT
SYSFS_COMPAT=0
SYSFS_NOT_COMPAT=$NOT_COMPAT
PKG_COMPAT=1
PKG_NOT_COMPAT=$MISSING_OK
LOG_AUTH_COMPAT=1
LOG_SECURE_COMPAT=1
LOG_BTMP_COMPAT=1
LOG_WTMP_COMPAT=1
LOG_UTMP_COMPAT=1
LOG_SYSLOG_COMPAT=1
LOG_MESSAGES_COMPAT=1
LOG_BASH_COMPAT=3

PY_COMPAT=0
$check_python && PY_NOT_COMPAT=$NOT_COMPAT || PY_NOT_COMPAT=$MISSING_OK

# Agent
DARWIN_MIN_KERNVER=16.0.0
LINUX_MIN_KERNVER=2.6.23
# Engine
MIN_PYVER=2.6.2
MAX_PYVER=3.11.100

# Things to check
os=''
kernver=''
pyver=''
pkg=''

if echo -e '' | grep -F -- -e >/dev/null 2>&1; then
    echo_flag=
else
    echo_flag=-e
fi

say() {
    echo $echo_flag "$1"
    append_output "$1"
}

# add_scanner_compat [num]: the more [num], the more compatible
add_scanner_compat() {
    tmp="${1:-0}"
    scanner_compat=$(expr $scanner_compat + $tmp)
    if [ -z "$2" ]; then
        return 0
    fi

    if [ $tmp -lt 0 ]; then
        error "$2"
    elif [ $tmp -eq 0 ]; then
        info "$2"
    else
        good "$2"
    fi
}

add_agent_compat() {
    tmp="${1:-0}"
    agent_compat=$(expr $agent_compat + $tmp)
    if [ -z "$2" ]; then
        return 0
    fi

    if [ $tmp -lt 0 ]; then
        error "$2"
    elif [ $tmp -eq 0 ]; then
        info "$2"
    else
        good "$2"
    fi
}

append_output() {
    if [ -n "$output" ]; then
        output="$output\n$@"
    else
        output="$@"
    fi
}

log() {
    echo $echo_flag "$@"
    append_output "$@"
}

info() {
    say "${blue}[*]${white} $1"
}

good() {
    say "${green}[+]${white} $1"
}

warn() {
    say "${yellow}[*]${white} $1"
}

error() {
    say "${red}[-]${white} $1"
}

fail() {
    error "$1"
    exit 1
}

section() {
    say "${cyan}[$1]${white}"
}

main() {
    echo "Script version: $VERSION"
    check_system
    check_scanner

    output_report
}

check_system() {
    section System

    arch="$(uname -m)"
    kernel="$(uname -s)"
    if [ "$arch" = "x86_64" ]; then
        add_agent_compat 0 "Arch: x86_64"
    elif [ "$arch" = "arm64" ] && [ "$kernel" = "Darwin" ]; then
        add_agent_compat 0 "Arch: $arch"
    elif [ "$arch" = "aarch64" ] && [ "$kernel" = "Linux" ]; then
        add_agent_compat 0 "Arch: $arch"
    elif [ "$kernel" = "AIX" ] ; then
        if [ "$(getsystype -y)" = "64" ]; then
            add_agent_compat 0 "Arch: ppc64"
        else
            add_agent_compat $NOT_COMPAT "Agent doesn't support $(getsystype -y)-bit powerPC (AIX)"
        fi
    else
        add_agent_compat $NOT_COMPAT "Agent doesn't support arch '$arch'"
    fi

    # kernel version check
    case "$kernel" in
        Darwin)
            kernver=$(uname -r | cut -d- -f1)
            if _is_version_less_than "$kernver" $DARWIN_MIN_KERNVER; then
                add_agent_compat $NOT_COMPAT "Kernel too old: $kernver"
            else
                add_agent_compat 0 "Kernel: $kernver"
            fi
            ;;
        Linux)
            kernver=$(uname -r | cut -d- -f1)
            if _is_version_less_than "$kernver" $LINUX_MIN_KERNVER; then
                add_agent_compat $NOT_COMPAT "Kernel too old: $kernver"
            else
                add_agent_compat 0 "Kernel: $kernver"
            fi
            ;;
    esac

    # OS
    os=$(_get_os)
    if [ $? -ne 0 ]; then
        add_scanner_compat 0 "Not officially supported: $os"
    else
        add_scanner_compat 0 "Officially supported OS: $os"
    fi
    if [ "$(uname -s)" = Linux ]; then
        check_init
        check_libc
    fi

    if [ $(df -P /tmp|awk 'NR==2{print$4}') -gt 102400 ]; then
        add_agent_compat 0 "Enough disk size for /tmp: $(get_dir_avail_size /tmp)"
    else
        add_agent_compat $NOT_COMPAT "Not enough disk size for /tmp: $(get_dir_avail_size /tmp) (need 100MB)"
    fi

    if [ $(df -P /var/log|awk 'NR==2{print$4}') -gt 102400 ]; then
        add_agent_compat 0 "Enough disk size for /var/log: $(get_dir_avail_size /var/log)"
    else
        add_agent_compat $NOT_COMPAT "Not enough disk size for /var/log: $(get_dir_avail_size var/log) (need 100MB)"
    fi

    if [ "$os" != AIX ]; then
        varlib_size=409600 # MPM pattern
        varlib_human='400MB'
    else
        varlib_size=102400
        varlib_human='100MB'
    fi

    if [ $(df -P /var/lib|awk 'NR==2{print$4}') -gt $varlib_size ]; then
        add_agent_compat 0 "Enough disk size for /var/lib: $(get_dir_avail_size /var/lib)"
    else
        add_agent_compat $NOT_COMPAT "Not enough disk size for /var/lib: $(get_dir_avail_size var/lib) (need $varlib_human)"
    fi
}

get_dir_avail_size() {
    out="$(df -Ph "$1" 2>/dev/null)"
    [ $? -eq 0 ] && \
        echo "$out" | awk 'NR==2{print$4}' || \
        df -P "$1"|awk 'NR==2{print$4}'
}

check_init() {
    _is_container && add_agent_compat 0 "Init system: container" && return 0

    _init=$(_get_init_system)
    test $? -eq 0 && add_agent_compat 0 "Init system: $_init" && return 0
    add_agent_compat $NOT_COMPAT "No compatible init system found"
}

_is_container() {
    egrep '[a-fA-F0-9]{64}$' /proc/self/cpuset >/dev/null 2>&1
}

_get_init_system() {
    # /proc/[pid]/comm (since 2.6.33)
    case "$(cat /proc/1/comm 2>/dev/null||echo init)" in
        systemd)
            test -d /run/systemd/system && echo systemd && return 0
            ;;
        upstart)
            test -d /etc/init && echo upstart && return 0
            ;;
        init)
            test -d /etc/init.d && echo init && return 0
            ;;
    esac
    echo unknown
    return 1
}

_version_part() {
    echo "$1" | cut -d. -f$2
}

# _is_version_less_than 1.2.3 1.2.4  # true
_is_version_less_than() {
    this="$1"
    other="$2"

    if [ -z "$this" -o -z "$other" ]; then
        fail "Comparing empty versions: '$this' v.s. '$other'"
    fi

    for i in 1 2 3; do
        n1=$(_version_part "$this" $i)
        n2=$(_version_part "$other" $i)
        test $n1 -lt $n2 && return 0
        test $n1 -gt $n2 && return 1
    done
    return 1
}

_get_os() {
    os="$(uname -s)"
    case "$os" in
        Darwin)
            echo macOS "$(sw_vers|grep ^ProductVersion|awk '{print $2}')"
            return 0
            ;;
        Linux)
            tmp=$(lsb_release -a 2>/dev/null; cat /etc/issue 2>/dev/null; cat /etc/*release 2>/dev/null)
            for os in Ubuntu Debian CentOS; do
                echo "$tmp" | grep -i $os >/dev/null 2>&1 && log $os && return 0
            done
            echo "$tmp" | grep -i 'Red Hat Enterprise' >/dev/null 2>&1 && log RHEL && return 0
            head -n1 /etc/issue 2>/dev/null
            ;;
        AIX)
            echo AIX && return 0;;
        *)
            echo "$os"
            ;;
    esac
    return 1
}

check_libc() {
    libc="$(ldd /bin/sh | grep -F libc. | sed 's/^[ \t]*//')"
    ldd /bin/sh 2>/dev/null | grep /libc.so.6 >/dev/null
    if [ "$?" -eq 0 ]; then
        add_agent_compat 0 "Compatible libc: $libc"
    else
        add_agent_compat $NOT_COMPAT "Incompatible libc: $libc"
    fi
    unset libc
}

check_scanner() {
    section Scanner
    check_python
    if [ "$(uname -s)" = Linux ]; then
        check_procfs
        check_sysfs
        check_package
        check_log
    fi
}

_has_python_framework() {
    [ -d "/Library/Developer/CommandLineTools/Library/Frameworks/$1" ] \
    && [ -d "/Applications/Xcode.app/Contents/Developer/Library/Frameworks/$1" ]
}

check_python() {
    case "$(uname -s)" in
        Darwin)
            py=$(_get_command python) && case "$py" in
                /usr/bin/python) _has_python_framework Python.framework || py='';;
            esac
            [ -z "$py" ] && py=$(_get_command python3) && case "$py" in
                /usr/bin/python3) _has_python_framework Python3.framework || py='';;
            esac
            ;;
        *) py=$(_get_command python) || py=$(_get_command python3) || for platform_python in /usr/libexec/platform-python /usr/libexec/platform-python3; do
                [ -f "$platform_python" ] && py=$platform_python
            done
            ;;
    esac
    if [ -z "$py" ]; then
        add_scanner_compat $PY_NOT_COMPAT "Python not installed"
        return 1
    fi
    pyver=$($py -V 2>&1 | egrep -o '[0-9]+[.][0-9]+[.][0-9]+')
    [ -z "$pyver" ] && add_scanner_compat $PY_NOT_COMPAT "Python ($py) is not functional" && return 1
    _is_version_less_than $pyver $MIN_PYVER && add_scanner_compat $PY_NOT_COMPAT "Python $pyver" && return 1
    _is_version_greater_than $pyver $MAX_PYVER && add_scanner_compat $PY_NOT_COMPAT "Python $pyver" && return 1
    missing=$(cat <<! | $py
import sys
pkgs = (
    'atexit',
    'base64',
    'binascii',
    'calendar',
    'codecs',
    'collections',
    ('configparser', 'ConfigParser'),
    'contextlib',
    'copy',
    'ctypes',
    'datetime',
    'errno',
    'fnmatch',
    'functools',
    'glob',
    'gzip',
    'hashlib',
    'inspect',
    'io',
    'itertools',
    'json',
    'logging',
    'mmap',
    'multiprocessing',
    'operator',
    'os.path',
    'pipes',
    'platform',
    'pwd',
    're',
    'resource',
    'shlex',
    'signal',
    'socket',
    'stat',
    'string',
    'struct',
    'subprocess',
    'sys',
    'tempfile',
    'time',
    'traceback',
    'uuid',
    'zlib',
)
missing = []
for pkg in pkgs:
    if isinstance(pkg, tuple):
        for alt in pkg:
            try:
                __import__(alt)
                break # found at least 1 alternative
            except Exception:
                pass
        else:
            missing.append(pkg[0])
    else:
        try:
            __import__(pkg)
        except Exception:
            missing.append(pkg)
if missing:
    sys.stdout.write(', '.join(missing))
    sys.exit(1)
sys.exit(0)
!
)
    test $? -eq 0 || { add_scanner_compat $NOT_COMPAT "Missing python packages: $missing" && return 1; }
    add_scanner_compat 0 "Python $pyver ($py)"
}

_is_version_greater_than() {
    _is_version_less_than "$2" "$1"
}

_has_command() {
    if command -v sh >/dev/null 2>&1; then
        command -v "$1" >/dev/null 2>&1
    else
        which "$1" >/dev/null 2>&1
    fi
}

_which_command() {
    if command -v sh >/dev/null 2>&1; then
        command -v "$1"
    else
        which "$1"
    fi
}

_get_command() {
    _has_command "$1" && _which_command "$1"
}

check_procfs() {
    test -d /proc || { error "No /proc"; add_scanner_compat $PROCFS_NOT_COMPAT; return 1; }
    test -f /proc/1/task/1/sched \
        && test -h /proc/1/exe \
        && test -d /proc/net \
        && test -d /proc/self \
        && test -d /proc/self/net \
        && test -f /proc/1/status \
        && test -f /proc/1/cmdline \
        && test -d /proc/1/fd \
        && test -f /proc/1/stat \
        || { error "Not Linux /proc"; add_scanner_compat $PROCFS_NOT_COMPAT; return 1; }
    add_scanner_compat $PROCFS_COMPAT "Standard Linux /proc"
    return 0
}

check_sysfs() {
    test -d /sys || { error "No /sys"; add_scanner_compat $SYSFS_NOT_COMPAT; return 1; }
    test -d /sys/firmware \
        && test -d /sys/class \
        && test -d /sys/devices \
        || { error "Not Linux /sys"; add_scanner_compat $SYSFS_NOT_COMPAT; return 1; }
    add_scanner_compat $SYSFS_COMPAT "Standard Linux /sys"
    return 0
}

check_package() {
    for tmp in dpkg rpm; do
        if _has_command "$tmp"; then
            pkg="$tmp"
            add_scanner_compat $PKG_COMPAT "Package system: $pkg"
            return 0
        fi
    done
    add_scanner_compat $PKG_NOT_COMPAT "Unknown package system"
    return 1
}

check_log() {
    test -f /var/log/auth.log && add_scanner_compat $LOG_AUTH_COMPAT "/var/log/auth.log"
    test -f /var/log/secure && add_scanner_compat $LOG_SECURE_COMPAT "/var/log/secure"
    test -f /var/log/btmp && add_scanner_compat $LOG_BTMP_COMPAT "/var/log/btmp"
    test -f /var/log/wtmp && add_scanner_compat $LOG_WTMP_COMPAT "/var/log/wtmp"
    test -f /var/run/utmp && add_scanner_compat $LOG_UTMP_COMPAT "/var/run/utmp"
    test -f /var/log/syslog && add_scanner_compat $LOG_SYSLOG_COMPAT "/var/log/syslog"
    test -f /var/log/messages && add_scanner_compat $LOG_MESSAGES_COMPAT "/var/log/messages"
    head -n1 ~/.bash_history 2>/dev/null | grep -E '^#[ ]*[0-9]+' >/dev/null 2>&1 && add_scanner_compat $LOG_BASH_COMPAT "bash history with timestamp"
}

output_report() {
    section Compatibility
    if [ $scanner_compat -ge 0 ]; then
        log "Scanner: ${green}Compatible${white}"
    else
        log "Scanner: ${red}Incompatible${white}"
    fi
    if [ $agent_compat -ge 0 ]; then
        log "Agent: ${green}Compatible${white}"
    else
        log "Agent: ${red}Incompatible${white}"
    fi

    if $write_report_to_file; then
        tmp=$(mktemp --suffix=.gz)
        echo "$output"|gzip -c > $tmp

        info "Bring home: ${yellow}$tmp${white}"
    fi
}

main

(test ${scanner_compat:-0} -lt 0 || test ${agent_compat:-0} -lt 0 || test ${compat:-0} -lt 0) && exit 2
}

$force_install && {
	echo >&2 "Uninstalling cydroned..."
	[ -x /usr/local/bin/cydroned ] && {
	 	/usr/local/bin/cydroned -ctrl force-uninstall
	 	[ -x /usr/local/bin/cydroned ] && /usr/local/bin/cydroned -uninstall
	}
	pgrep cydroned && killall cydroned
	rm -rf /etc/cydroned /var/lib/cydroned /usr/local/bin/cydroned /var/log/cydroned /var/log/cydroned.log /lib/systemd/system/cydroned.service /etc/init/cydroned.conf /etc/init.d/cydroned
}

(
cat <<"EOF" | /bin/sh
(debug=${debug:-false};[ "$debug" != "false" ] && debug=true || debug=false;download_log=/dev/null;$debug && set -x && download_log=/tmp/xensor_installer.err;xensor_url="https://10.109.234.120:443";xensor_url_http="$(echo "$xensor_url" | sed s/https/http/g)";[ -n "443" ] && xensor_url_http="$(echo "$xensor_url_http" | sed s/:443/:80/g)";fetch_proxy="";[ -n "$fetch_proxy" ] && export http_proxy="$fetch_proxy" && export https_proxy="$fetch_proxy";curl="curl${fetch_proxy:+ -x $fetch_proxy}";appid=A00003;uid=$(id -u);[ $uid -ne 0 ] && sudo=sudo && $sudo -v || [ $uid -eq 0 ] || { echo Please run as root or sudoer; exit 1; };agent=cydroned;install_dir=/usr/local/bin;[ -f $install_dir/$agent ] && (($install_dir/$agent -id|grep ^En >/dev/null 2>&1&&pgrep $agent >/dev/null 2>&1;) || (rm -f $install_dir/$agent; false;);) && echo >&2 Already installed or running && exit 1;chmod_x="$sudo chmod +x $agent";cur_os=$(uname|tr A-Z a-z|sed s/aix/linux/g);case "$(uname -m)" in x86) arch=386;; x86_64) arch=amd64;; aarch64|arm64) arch=arm64;; *) arch=ppc64;; esac;case "$appid" in *3) installer_os=linux;; *5) installer_os=darwin;; esac;[ "$cur_os" != "$installer_os" ] && echo >&2 "ERROR: You are trying to install $installer_os agent on $cur_os" && exit 1;xdl_path="xdl/_/$appid/$arch/$cur_os/$agent";install_cmd="$sudo ./$agent -sync 5 -url $xensor_url -apikey 1a36c2c70c3542a38f0c2efdb3da1ea4 -pubkey MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEArh0qQ26cUAovxDlfQbXMWBd5A1yRmIB9qdtRZ7JBQ/dJYkC2i/4hl2ceD0H5WXPnQ1qgZ5BOGDLcusiL46fIPSPlS2wJDllHB9RzG8mFwLjpxS6cHl2PpmbSULKIdfD/bHtqIDeBtQqjkz0b1hbzXiWK5Dpx97lWJXhhl36Yi+kBc+x9gY/g0hJnzGBgWEPJgoxaxjVGG/EYaBl+J2cBvIjCiUF3FTijPsH+dv26LqL6RlBKGUWqt1tiy1uFr9Lp/NyYAeqYgRDqZYaALKZ07GJF4hbfJQ74Xo150Pl4cr6WZ3lt+PhkxpGJU7St0vPJB8DQiRoeJlo48Ot9UEMARwIDAQAB -background";(((test -f $agent && ./$agent -id|grep ^En >/dev/null 2>&1;) && (mkdir -p $install_dir;cp $agent $install_dir;cd $install_dir;$chmod_x && $install_cmd;);) || ($sudo mkdir -p $install_dir;cd $install_dir;rm -f $agent;export PERL_LWP_SSL_VERIFY_HOSTNAME=0;(for path in $xdl_path $appid/$agent; do for base_url in $xensor_url $xensor_url_http; do url=$base_url/$path;$sudo wget --no-check-certificate -qO $agent $url 2>>$download_log && exit 0;$sudo $curl -kLo $agent $url 2>>$download_log && exit 0;$sudo perl -e "use LWP::Simple;is_error(getstore('$url','$install_dir/$agent')) and die;" 2>>$download_log && exit 0;$sudo perl -e '$url=shift; $file_to_save=shift; die "Invalid URL" unless $url=~m{^(https?)://([^/:]+)(?::(\d+))?(/.*)}; $scheme=$1; $host=$2; $port=$3//($scheme eq "https"?443:80);$path=$4; if($scheme eq "https"){require IO::Socket::SSL; IO::Socket::SSL->import; $sock=IO::Socket::SSL->new(PeerHost=>$host,PeerPort=>$port,SSL_verify_mode=>IO::Socket::SSL::SSL_VERIFY_NONE) or die "SSL socket: $!\n";}else{require IO::Socket::INET; IO::Socket::INET->import; $sock=IO::Socket::INET->new(PeerAddr=>$host,PeerPort=>$port) or die "Socket: $!\n";} print $sock "GET $path HTTP/1.1\r\nHost: $host\r\nConnection: close\r\n\r\n"; open(my $file, ">", $file_to_save) or die "File: $!\n"; $headers_finished=0; while(<$sock>){if(!$headers_finished && $_ eq "\r\n"){$headers_finished=1;next;}print $file $_ if $headers_finished;} close($file); close($sock);' "$url" "$install_dir/$agent" 2>>$download_log && exit 0;done; done;echo >&2 All download methods failed;exit 1;) && ((case "$cur_os" in linux) head -c4 $agent|tail -c3|grep ELF>/dev/null;; aix) file $agent | grep XCOFF>/dev/null;; darwin) file $agent | grep Mach-O>/dev/null;; *) echo >&2 Unsupported system: $cur_os; exit 1;; esac;) || (echo >&2 "Corrupt file was downloaded: $(file $agent | head -n1)";exit 1;);) && $chmod_x && $install_cmd;);) || ($debug && [ -f "$download_log" ] && echo >&2 "==== Download log ====" && cat >&2 "$download_log" && echo >&2 "====================" && rm -f "$download_log";echo >&2 Installation failed;echo >&2 "Please download $xensor_url/$xdl_path manually and run this command as root or sudoer: $chmod_x && $install_cmd";rm -f $install_dir/$agent;exit 1;);) && echo Agent is up and running;# appid="A00003" group="資創中心(研究)" xensor="https://10.109.234.120:443" proxy="" pac="" fetch_proxy="" taskmgr="0.54.5" created_at="2026-10-14T15:25:04+08:00"
EOF
) >/var/log/cydroned-install.log 2>&1

rc=$?
cat /var/log/cydroned-install.log
[ $rc -ne 0 ] && {
	diagnosis 2>/tmp/cydroned-diagnosis.log
	contact_cycraft=$(grep '^Please send' /tmp/cydroned-diagnosis.log)
	[ -z "$contact_cycraft" ] && contact_cycraft='Please contact CyCraft'
	echo >&2 "Installation failed. $contact_cycraft if you cannot resolve the problem."
	rm -f /tmp/cydroned-diagnosis.log
}
rm -f /var/log/cydroned-install.log
exit $rc
