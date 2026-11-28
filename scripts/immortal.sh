#!/bin/bash
#=================================================
# System Required: Linux
# Version: 1.0
# License: MIT
# Author: SuLingGG
# Blog: https://mlapp.cn
#=================================================

now_dir=$(pwd)
clone_dir="${now_dir}/../git_clone_temporary_space"
mkdir -p "$clone_dir"

function github_partial_clone() {
    local author_name="$1"
    local repository_name="$2"
    local branch_name="$3"
    local required_dir="$4"
    local saved_dir="$5"
    local reset_commit="$6"
    local url_prefix="https://github.com/"
    
    local branch_option=""
    if [ "$branch_name" != "use_default_branch" ]; then
        branch_option="-b ${branch_name}"
    fi

    mkdir -p "$saved_dir"

    # Create author-specific directory to avoid conflicts between different authors with same repo names
    local repo_path="${clone_dir}/${author_name}/${repository_name}"
    
    # Only clone if repository doesn't exist
    if [ ! -d "$repo_path" ]; then
        mkdir -p "${clone_dir}/${author_name}"
        if [ -n "$reset_commit" ]; then
            echo "Fetching ${author_name}/${repository_name} at commit ${reset_commit}..."
            git init "$repo_path"
            pushd "$repo_path" > /dev/null
            git remote add origin "${url_prefix}${author_name}/${repository_name}.git"
            git fetch --depth=1 origin "$reset_commit"
            git checkout FETCH_HEAD
            popd > /dev/null
        else
            echo "Cloning ${author_name}/${repository_name} for the first time..."
            git clone --depth=1 ${branch_option} "${url_prefix}${author_name}/${repository_name}.git" "$repo_path"
        fi
    else
        echo "Reusing existing ${author_name}/${repository_name} repository..."
    fi

    # Copy (not move) files to preserve the repository for future use
    if [ -d "${repo_path}/${required_dir}" ]; then
        cp -r "${repo_path}/${required_dir}/"* "$saved_dir/"
    else
        # 上游删除/改名目录时留下空目录会掩盖问题，直接清掉并在 Actions 里标红
        rmdir "$saved_dir" 2>/dev/null
        echo "::error::Directory ${required_dir} not found in ${author_name}/${repository_name}"
        return 1
    fi
}

# Gloang
rm -rf feeds/packages/lang/golang
git clone https://github.com/sbwml/packages_lang_golang feeds/packages/lang/golang

# Rust
rm -rf feeds/packages/lang/rust
git clone --depth=1 https://github.com/sbwml/packages_lang_rust feeds/packages/lang/rust

# Docker ecosystem
rm -rf feeds/packages/utils/docker
rm -rf feeds/packages/utils/dockerd
rm -rf feeds/packages/utils/runc
rm -rf feeds/packages/utils/containerd
rm -rf feeds/luci/applications/luci-app-dockerman
git clone --depth=1 https://github.com/sbwml/packages_utils_docker.git feeds/packages/utils/docker
git clone --depth=1 https://github.com/sbwml/packages_utils_dockerd.git feeds/packages/utils/dockerd
git clone --depth=1 https://github.com/sbwml/packages_utils_runc.git feeds/packages/utils/runc
git clone --depth=1 https://github.com/sbwml/packages_utils_containerd.git feeds/packages/utils/containerd
# 保留 urfave/cli 的 go:embed 资源，Go 默认源码复制规则会遗漏这些非代码文件。
sed -i 's|^GO_PKG_INSTALL_EXTRA:=|GO_PKG_INSTALL_EXTRA:=vendor/github.com/urfave/cli/v3/autocomplete/ vendor/github.com/urfave/cli-docs/v3/.*[.]gotmpl |' \
    feeds/packages/utils/containerd/Makefile
git clone --depth=1 https://github.com/sbwml/luci-app-dockerman.git feeds/luci/applications/luci-app-dockerman

mkdir -p package/community
pushd package/community

git clone --depth=1 https://github.com/nikkinikki-org/OpenWrt-nikki
git clone --depth=1 https://github.com/linkease/istore

# Add luci-app-watchcat-plus
rm -rf ../../customfeeds/luci/applications/luci-app-watchcat-plus
git clone https://github.com/0x676e67/luci-app-watchcat-plus.git

# Add Lienol's Packages — 按需取用，避免与其它来源（sbwml / customfeeds）同名冲突
# 三个 LuCI 自带的同名版需要先删，留位给 Lienol 版
rm -rf ../../customfeeds/luci/applications/luci-app-kodexplorer
rm -rf ../../customfeeds/luci/applications/luci-app-ipsec-server
rm -rf ../../customfeeds/luci/applications/luci-app-openvpn-server
# 真正想用的 Lienol 子包（不再 clone 整个仓库，避免 other/luci-app-diskman、
# other/luci-app-dockerman、other/luci-app-adguardhome、other/parted 等同名包参与扫描）
github_partial_clone Lienol openwrt-package main luci-app-ipsec-server    luci-app-ipsec-server
github_partial_clone Lienol openwrt-package main luci-app-kodexplorer     luci-app-kodexplorer
github_partial_clone Lienol openwrt-package main luci-app-pptp-server     luci-app-pptp-server
github_partial_clone Lienol openwrt-package main luci-app-openvpn-server  luci-app-openvpn-server
# 清理 Lienol 默认带过来的旧 uci config，避免覆盖用户配置
rm -rf luci-app-openvpn-server/root/etc/config

# Add luci-app-socat
rm -rf ../../customfeeds/luci/applications/luci-app-socat
github_partial_clone sbwml openwrt_pkgs use_default_branch luci-app-socat luci-app-socat
# Move socat from services to network menu
sed -i 's|admin/services/socat|admin/network/socat|g' luci-app-socat/root/usr/share/luci/menu.d/luci-app-socat.json

# Add luci-app-irqbalance by QiuSimons https://github.com/QiuSimons/OpenWrt-Add
github_partial_clone QiuSimons OpenWrt-Add use_default_branch luci-app-irqbalance luci-app-irqbalance

# Add luci-app-netspeedtest
rm -rf ../../customfeeds/packages/net/ookla-speedtest
rm -rf ../../customfeeds/packages/net/homebox
rm -rf ../../customfeeds/luci/applications/luci-app-netspeedtest
git clone --depth=1 https://github.com/sirpdboy/netspeedtest

# Add luci-app-taskplan
rm -rf ../../customfeeds/luci/applications/luci-app-taskplan
git clone --depth=1 https://github.com/sirpdboy/luci-app-taskplan
# 移除control菜单定义，只保留taskplan项到system菜单下
sed -i '/"admin\/control": {/,/^[[:space:]]*},$/d' luci-app-taskplan/luci-app-taskplan/root/usr/share/luci/menu.d/luci-app-taskplan.json
sed -i 's/"admin\/control\/taskplan"/"admin\/system\/taskplan"/g' luci-app-taskplan/luci-app-taskplan/root/usr/share/luci/menu.d/luci-app-taskplan.json

# Replace luci-app-netdata with sirpdboy's version (adds settings & config editor)
rm -rf ../../customfeeds/luci/applications/luci-app-netdata
git clone --depth=1 https://github.com/MilesPoupart/luci-app-netdata

# Add mosdns
rm -rf ../../customfeeds/packages/net/mosdns
rm -rf ../../customfeeds/packages/utils/v2dat
rm -rf ../../customfeeds/luci/applications/luci-app-mosdns
git clone --depth=1 https://github.com/sbwml/luci-app-mosdns

# Add custom smartdns from MilesPoupart/packages
rm -rf ../../customfeeds/packages/net/smartdns
# git clone --depth=1 https://github.com/pymumu/openwrt-smartdns ../../customfeeds/packages/net/smartdns
git clone --depth=1 https://github.com/MilesPoupart/openwrt-smartdns ../../customfeeds/packages/net/smartdns

# Add zerotier
rm -rf ../../customfeeds/packages/net/zerotier
rm -rf ../../customfeeds/luci/applications/luci-app-zerotier
git clone --depth=1 https://github.com/sbwml/feeds_packages_net_zerotier.git ../../customfeeds/packages/net/zerotier
github_partial_clone sbwml openwrt_pkgs use_default_branch luci-app-zerotier luci-app-zerotier
# Move zerotier from services to vpn menu
sed -i 's|admin/services/zerotier|admin/vpn/zerotier|g' luci-app-zerotier/root/usr/share/luci/menu.d/luci-app-zerotier.json

# Add luci-app-ustreamer
rm -rf ../../customfeeds/luci/applications/luci-app-ustreamer
github_partial_clone immortalwrt luci master applications/luci-app-ustreamer ../../customfeeds/luci/applications/luci-app-ustreamer

# Add luci-app-ssr-plus
git clone --depth=1 https://github.com/fw876/helloworld
# UPX 是软件包的宿主工具，统一安装和调用 hostpkg 下的版本。
sed -i 's|$(STAGING_DIR_HOST)/bin/upx|$(STAGING_DIR_HOSTPKG)/bin/upx|g' \
    helloworld/mihomo/Makefile helloworld/xray-core/Makefile
sed -i 's|$(STAGING_DIR_HOST)/bin|$(HOST_BUILD_PREFIX)/bin|g' \
    helloworld/upx/Makefile

# Add luci-app-passwall
rm -rf ../../customfeeds/luci/applications/luci-app-passwall
rm -rf ../../customfeeds/luci/applications/luci-app-passwall2
rm -rf ../../customfeeds/packages/net/chinadns-ng
rm -rf ../../customfeeds/packages/net/dns2socks
rm -rf ../../customfeeds/packages/net/geoview
rm -rf ../../customfeeds/packages/net/hysteria
rm -rf ../../customfeeds/packages/net/ipt2socks
rm -rf ../../customfeeds/packages/net/microsocks
rm -rf ../../customfeeds/packages/net/naiveproxy
rm -rf ../../customfeeds/packages/net/shadow-tls
rm -rf ../../customfeeds/packages/net/shadowsocks-libev
rm -rf ../../customfeeds/packages/net/shadowsocks-rust
rm -rf ../../customfeeds/packages/net/shadowsocksr-libev
rm -rf ../../customfeeds/packages/net/simple-obfs
rm -rf ../../customfeeds/packages/net/sing-box
rm -rf ../../customfeeds/packages/net/tcping
rm -rf ../../customfeeds/packages/net/trojan-plus
rm -rf ../../customfeeds/packages/net/tuic-client
rm -rf ../../customfeeds/packages/net/v2ray-geodata
rm -rf ../../customfeeds/packages/net/v2ray-plugin
rm -rf ../../customfeeds/packages/net/xray-core
rm -rf ../../customfeeds/packages/net/xray-plugin
git clone --depth=1 https://github.com/Openwrt-Passwall/openwrt-passwall
git clone --depth=1 https://github.com/Openwrt-Passwall/openwrt-passwall2
git clone --depth=1 https://github.com/Openwrt-Passwall/openwrt-passwall-packages

# Add other applications
rm -rf ../../customfeeds/luci/applications/luci-app-onliner
git clone --depth=1 https://github.com/rufengsuixing/luci-app-onliner
rm -rf ../../customfeeds/luci/applications/luci-app-wechatpush
git clone --depth=1 https://github.com/tty228/luci-app-wechatpush.git

# Add ddnsto & linkease
# 统一取自 linkease 官方 monorepo：nas-packages（后端）+ nas-packages-luci（前端）。
# ddnsto-openwrt-package 与 nas-packages 内的 ddnsto 目前逐字节相同，但只有 monorepo 在持续维护。
github_partial_clone linkease nas-packages     use_default_branch network/services/ddnsto  ddnsto
github_partial_clone linkease nas-packages-luci use_default_branch luci/luci-app-ddnsto    luci-app-ddnsto
# 用经典版 linkease（1.7.5）。完整版 linkeasefull 装机约 207MB 且必须先在 LuCI 里选一块持久化数据盘才肯启动，
# 两者还互斥（linkeasefull.init 见到 linkease.enabled=1 会拒绝启动，且同占 8897），故只拉经典版。
# 1.7.5 起共用二进制拆到 linkease-common-bin，文件管理界面拆到 luci-lib-linkeasefile，两者缺一不可。
github_partial_clone linkease nas-packages     use_default_branch network/services/linkease            linkease
github_partial_clone linkease nas-packages     use_default_branch network/services/linkease-common-bin linkease-common-bin
github_partial_clone linkease nas-packages-luci use_default_branch luci/luci-app-linkease        luci-app-linkease
github_partial_clone linkease nas-packages-luci use_default_branch luci/luci-lib-linkeasefile    luci-lib-linkeasefile
# linkmount 已被上游删除（功能并入 linkeasefull），ffmpeg-remux 也不再被 linkease 引用，均不再拉取

# Add OpenClash
rm -rf ../../customfeeds/luci/applications/luci-app-openclash
github_partial_clone vernesong OpenClash use_default_branch luci-app-openclash luci-app-openclash

# Patch OpenClash: ISP SNI-blocking fix (remove proxy:DIRECT, inject sub_ua)
OPENCLASH_OVERWRITE="luci-app-openclash/root/etc/openclash/custom/openclash_custom_overwrite.sh"
if [ -f "$OPENCLASH_OVERWRITE" ]; then
    sed -i '/^exit 0$/d' "$OPENCLASH_OVERWRITE"
    cat "$GITHUB_WORKSPACE/data/openclash/openclash_provider_fix.sh" >> "$OPENCLASH_OVERWRITE"
    echo "exit 0" >> "$OPENCLASH_OVERWRITE"
    echo "OpenClash: provider fix injected into custom overwrite script."
fi
cp -f "$GITHUB_WORKSPACE/data/openclash/openclash_isp_block_test.sh" \
    luci-app-openclash/root/usr/share/openclash/openclash_isp_block_test.sh
chmod +x luci-app-openclash/root/usr/share/openclash/openclash_isp_block_test.sh
echo "OpenClash: ISP block test script installed."

# add wrtbwmon
github_partial_clone brvphoenix luci-app-wrtbwmon use_default_branch luci-app-wrtbwmon luci-app-wrtbwmon
github_partial_clone brvphoenix wrtbwmon use_default_branch wrtbwmon wrtbwmon

# Add luci-app-poweroffdevice
git clone --depth=1 https://github.com/sirpdboy/luci-app-poweroffdevice

# Add bandix; pin 0.12.12 to avoid the upstream "version null" update.
git clone --depth=1 https://github.com/timsaya/openwrt-bandix || exit 1
git -C openwrt-bandix fetch --depth=1 origin 0760d1f5b52d1a2317dfd171ab00fe6543a9a0c4 &&
    git -C openwrt-bandix checkout --detach 0760d1f5b52d1a2317dfd171ab00fe6543a9a0c4 || exit 1
git clone --depth=1 https://github.com/timsaya/luci-app-bandix

# Add luci-theme
rm -rf ../../customfeeds/luci/themes/luci-theme-argon
rm -rf ../../customfeeds/luci/applications/luci-app-argon-config
git clone --depth=1 https://github.com/jerrykuku/luci-theme-argon
rm -rf ./luci-theme-argon/htdocs/luci-static/argon/img/bg1.jpg
cp -f "$GITHUB_WORKSPACE/data/bg1.jpg" luci-theme-argon/htdocs/luci-static/argon/img/bg1.jpg
rm -rf ../../customfeeds/luci/themes/luci-theme-design
rm -rf ../../customfeeds/luci/applications/luci-app-design-config
git clone --depth=1 https://github.com/0x676e67/luci-app-design-config
git clone --depth=1 https://github.com/0x676e67/luci-theme-design

# Add subconverter
git clone --depth=1 https://github.com/tindy2013/openwrt-subconverter

# Add luci-app-lucky
rm -rf ../../customfeeds/packages/net/lucky
rm -rf ../../customfeeds/luci/applications/luci-app-lucky
git clone --depth=1 https://github.com/gdy666/luci-app-lucky

# Add openlist2
rm -rf ../../customfeeds/packages/net/openlist
rm -rf ../../customfeeds/luci/applications/luci-app-openlist
rm -rf ../../customfeeds/packages/net/openlist2
rm -rf ../../customfeeds/luci/applications/luci-app-openlist2
git clone --depth=1 https://github.com/sbwml/luci-app-openlist2
# Move openlist2 from services to nas menu
sed -i 's|admin/services/openlist2|admin/nas/openlist2|g' luci-app-openlist2/luci-app-openlist2/root/usr/share/luci/menu.d/luci-app-openlist2.json

# Replace luci-app-diskman with sbwml's version
rm -rf ../../customfeeds/luci/applications/luci-app-diskman
git clone --depth=1 https://github.com/sbwml/luci-app-diskman

# qbittorrent
rm -rf ../../customfeeds/packages/net/qBittorrent
rm -rf ../../customfeeds/packages/libs/rblibtorrent
rm -rf ../../customfeeds/luci/applications/luci-app-qbittorrent
git clone --depth=1 https://github.com/sbwml/luci-app-qbittorrent

# ram free and quickfile
rm -rf ../../customfeeds/luci/applications/luci-app-ramfree
rm -rf ../../customfeeds/packages/utils/ramfree
rm -rf ../customfeeds/luci/applications/luci-app-quickfile
rm -rf ../customfeeds/packages/utils/quickfile
git clone --depth=1 https://github.com/sbwml/luci-app-ramfree
git clone --depth=1 https://github.com/sbwml/luci-app-quickfile

# replace luci-app-smartdns (using custom smartdns package from above)
rm -rf ../../customfeeds/luci/applications/luci-app-smartdns
git clone --depth=1 https://github.com/pymumu/luci-app-smartdns

# easytier
rm -rf ../../customfeeds/luci/applications/luci-app-easytier
rm -rf ../../customfeeds/packages/net/easytier
git clone --depth=1 https://github.com/EasyTier/luci-app-easytier.git

# Add luci-app-wolplus
rm -rf ../../customfeeds/luci/applications/luci-app-wolplus
github_partial_clone sundaqiang openwrt-packages use_default_branch luci-app-wolplus luci-app-wolplus

# Add OpenAppFilter
rm -rf ../../customfeeds/luci/applications/luci-app-openappfilter
rm -rf ../../customfeeds/packages/net/open-app-filter
git clone --depth=1 https://github.com/destan19/OpenAppFilter

# Add luci-aliyundrive-webdav
rm -rf ../../customfeeds/luci/applications/luci-app-aliyundrive-webdav
rm -rf ../../customfeeds/packages/multimedia/aliyundrive-webdav
github_partial_clone messense aliyundrive-webdav use_default_branch openwrt/aliyundrive-webdav aliyundrive-webdav
github_partial_clone messense aliyundrive-webdav use_default_branch openwrt/luci-app-aliyundrive-webdav luci-app-aliyundrive-webdav

# Add luci-app-oled (R2S Only)
git clone --depth=1 https://github.com/NateLol/luci-app-oled

# Replace nginx.config file
rm -rf ../../customfeeds/packages/net/nginx-util/files/nginx.config
cp -f "$GITHUB_WORKSPACE/configs/immortal/nginx.config" ../../customfeeds/packages/net/nginx-util/files/

BASE_DIR="$(pwd)"

# 使用 find 查找所有以 /po/zh-cn 结尾的目录
find "$BASE_DIR" -type d -path "*/po/zh-cn" | while IFS= read -r zh_cn_dir; do
    # 获取 po 目录的路径
    po_dir=$(dirname "$zh_cn_dir")
    
    # 定义 zh_Hans 目录的路径
    zh_Hans_dir="zh_Hans"

    # 使用 pushd 进入 po 目录
    pushd "$po_dir" > /dev/null
    if [ $? -ne 0 ]; then
        echo "错误: 无法进入目录: $po_dir"
        continue
    fi

    # 检查 zh_Hans 是否已经存在（包括文件、目录或链接）
    if [ ! -e "$zh_Hans_dir" ]; then
        # 创建指向 zh-cn 的软链接 zh_Hans
        ln -s "zh-cn" "$zh_Hans_dir"
        if [ $? -eq 0 ]; then
            echo "✅ 创建软链接: $po_dir/$zh_Hans_dir -> zh-cn"
        else
            echo "❌ 错误: 无法创建软链接: $po_dir/$zh_Hans_dir"
        fi
    fi

    # 使用 popd 返回原工作目录
    popd > /dev/null
    if [ $? -ne 0 ]; then
        echo "❌ 错误: 无法返回到原工作目录"
        exit 1
    fi
done

popd

# Cleanup function - uncomment if you want to clean up cloned repositories after build
cleanup_clone_dir() {
    echo "Cleaning up temporary clone directory..."
    rm -rf "$clone_dir"
}

# Uncomment the following line to enable automatic cleanup
cleanup_clone_dir

# Change default shell to zsh
sed -i 's/\/bin\/ash/\/usr\/bin\/zsh/g' package/base-files/files/etc/passwd
