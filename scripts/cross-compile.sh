#!/bin/bash

# File 插件交叉编译脚本
# 支持 Windows x64、macOS ARM64、Linux x64 三个平台

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 项目信息
PLUGIN_NAME="file"
VERSION="1.0.0"
BUILD_DIR="target/release"
DIST_DIR="dist"

echo -e "${BLUE}🚀 开始 File 插件交叉编译...${NC}"
echo -e "${BLUE}插件名称: ${PLUGIN_NAME}${NC}"
echo -e "${BLUE}版本: ${VERSION}${NC}"
echo ""

# 检查是否安装了必要的工具
check_tools() {
    echo -e "${YELLOW}🔍 检查编译工具...${NC}"
    
    # 检查 rustup
    if ! command -v rustup &> /dev/null; then
        echo -e "${RED}❌ rustup 未安装，请先安装 Rust${NC}"
        exit 1
    fi
    
    # 检查目标平台是否已安装
    local targets=("x86_64-pc-windows-gnu" "aarch64-apple-darwin" "x86_64-unknown-linux-gnu")
    for target in "${targets[@]}"; do
        if ! rustup target list --installed | grep -q "$target"; then
            echo -e "${YELLOW}📦 安装目标平台: $target${NC}"
            rustup target add "$target"
        fi
    done
    
    echo -e "${GREEN}✅ 编译工具检查完成${NC}"
    echo ""
}

# 创建分发目录
create_dist_dir() {
    echo -e "${YELLOW}📁 创建分发目录...${NC}"
    mkdir -p "$DIST_DIR"
    echo -e "${GREEN}✅ 分发目录创建完成${NC}"
    echo ""
}

# 编译 Windows x64
build_windows() {
    echo -e "${BLUE}🪟 编译 Windows x64...${NC}"
    
    # 设置 Windows 交叉编译环境
    export CC_x86_64_pc_windows_gnu=x86_64-w64-mingw32-gcc
    export CXX_x86_64_pc_windows_gnu=x86_64-w64-mingw32-g++
    export AR_x86_64_pc_windows_gnu=x86_64-w64-mingw32-ar
    
    cargo build --release --target x86_64-pc-windows-gnu
    
    if [ $? -eq 0 ]; then
        # 复制到分发目录
        cp "target/x86_64-pc-windows-gnu/release/lib${PLUGIN_NAME}.dll" "$DIST_DIR/"
        echo -e "${GREEN}✅ Windows x64 编译成功${NC}"
    else
        echo -e "${RED}❌ Windows x64 编译失败${NC}"
        exit 1
    fi
    echo ""
}

# 编译 macOS ARM64
build_macos_arm() {
    echo -e "${BLUE}🍎 编译 macOS ARM64...${NC}"
    
    cargo build --release --target aarch64-apple-darwin
    
    if [ $? -eq 0 ]; then
        # 复制到分发目录
        cp "target/aarch64-apple-darwin/release/lib${PLUGIN_NAME}.dylib" "$DIST_DIR/"
        echo -e "${GREEN}✅ macOS ARM64 编译成功${NC}"
    else
        echo -e "${RED}❌ macOS ARM64 编译失败${NC}"
        exit 1
    fi
    echo ""
}

# 编译 Linux x64
build_linux() {
    echo -e "${BLUE}🐧 编译 Linux x64...${NC}"
    
    # 设置 Linux 交叉编译环境
    export CC_x86_64_unknown_linux_gnu=x86_64-linux-gnu-gcc
    export CXX_x86_64_unknown_linux_gnu=x86_64-linux-gnu-g++
    export AR_x86_64_unknown_linux_gnu=x86_64-linux-gnu-ar
    
    cargo build --release --target x86_64-unknown-linux-gnu
    
    if [ $? -eq 0 ]; then
        # 复制到分发目录
        cp "target/x86_64-unknown-linux-gnu/release/lib${PLUGIN_NAME}.so" "$DIST_DIR/"
        echo -e "${GREEN}✅ Linux x64 编译成功${NC}"
    else
        echo -e "${RED}❌ Linux x64 编译失败${NC}"
        exit 1
    fi
    echo ""
}

# 创建分发包
create_package() {
    echo -e "${YELLOW}📦 创建分发包...${NC}"
    
    # 创建版本目录
    VERSION_DIR="$DIST_DIR/${PLUGIN_NAME}-${VERSION}"
    mkdir -p "$VERSION_DIR"
    
    # 复制插件文件
    cp "$DIST_DIR"/*.dll "$VERSION_DIR/" 2>/dev/null || true
    cp "$DIST_DIR"/*.dylib "$VERSION_DIR/" 2>/dev/null || true
    cp "$DIST_DIR"/*.so "$VERSION_DIR/" 2>/dev/null || true
    
    # 复制配置文件
    cp "config/plugin.json" "$VERSION_DIR/"
    cp "README.md" "$VERSION_DIR/"
    cp "examples/frontend_usage.ts" "$VERSION_DIR/"
    
    # 创建安装脚本
    cat > "$VERSION_DIR/install.sh" << 'EOF'
#!/bin/bash
# File 插件安装脚本

PLUGIN_DIR="$HOME/.lumen/plugins"
mkdir -p "$PLUGIN_DIR"

# 检测操作系统
case "$(uname -s)" in
    Darwin*)
        if [[ $(uname -m) == "arm64" ]]; then
            PLUGIN_FILE="libfile.dylib"
        else
            PLUGIN_FILE="libfile.dylib"
        fi
        ;;
    Linux*)
        PLUGIN_FILE="libfile.so"
        ;;
    CYGWIN*|MINGW*|MSYS*)
        PLUGIN_FILE="libfile.dll"
        ;;
    *)
        echo "不支持的操作系统: $(uname -s)"
        exit 1
        ;;
esac

if [ -f "$PLUGIN_FILE" ]; then
    cp "$PLUGIN_FILE" "$PLUGIN_DIR/"
    cp "plugin.json" "$PLUGIN_DIR/"
    echo "✅ File 插件安装成功到: $PLUGIN_DIR"
else
    echo "❌ 找不到适合当前平台的插件文件"
    exit 1
fi
EOF

    chmod +x "$VERSION_DIR/install.sh"
    
    # 创建 Windows 安装脚本
    cat > "$VERSION_DIR/install.bat" << 'EOF'
@echo off
REM File 插件安装脚本 (Windows)

set PLUGIN_DIR=%USERPROFILE%\.lumen\plugins
if not exist "%PLUGIN_DIR%" mkdir "%PLUGIN_DIR%"

if exist "libfile.dll" (
    copy "libfile.dll" "%PLUGIN_DIR%\"
    copy "plugin.json" "%PLUGIN_DIR%\"
    echo ✅ File 插件安装成功到: %PLUGIN_DIR%
) else (
    echo ❌ 找不到 Windows 插件文件
    exit /b 1
)
EOF

    # 创建压缩包
    cd "$DIST_DIR"
    tar -czf "${PLUGIN_NAME}-${VERSION}.tar.gz" "${PLUGIN_NAME}-${VERSION}"
    zip -r "${PLUGIN_NAME}-${VERSION}.zip" "${PLUGIN_NAME}-${VERSION}"
    
    echo -e "${GREEN}✅ 分发包创建完成${NC}"
    echo -e "${BLUE}📁 分发目录: $DIST_DIR/${NC}"
    echo -e "${BLUE}📦 压缩包: ${PLUGIN_NAME}-${VERSION}.tar.gz, ${PLUGIN_NAME}-${VERSION}.zip${NC}"
    echo ""
}

# 显示编译结果
show_results() {
    echo -e "${GREEN}🎉 交叉编译完成！${NC}"
    echo ""
    echo -e "${BLUE}📋 编译结果:${NC}"
    echo -e "${YELLOW}Windows x64:${NC} libfile.dll"
    echo -e "${YELLOW}macOS ARM64:${NC} libfile.dylib"
    echo -e "${YELLOW}Linux x64:${NC} libfile.so"
    echo ""
    echo -e "${BLUE}📁 文件位置:${NC}"
    ls -la "$DIST_DIR/"
    echo ""
    echo -e "${BLUE}📦 分发包:${NC}"
    ls -la "$DIST_DIR"/*.tar.gz "$DIST_DIR"/*.zip 2>/dev/null || true
}

# 主函数
main() {
    check_tools
    create_dist_dir
    
    # 根据当前平台选择性编译
    case "$(uname -s)" in
        Darwin*)
            if [[ $(uname -m) == "arm64" ]]; then
                build_macos_arm
                echo -e "${YELLOW}💡 提示: 在 macOS ARM64 上，只能编译 macOS ARM64 版本${NC}"
                echo -e "${YELLOW}💡 要编译其他平台，请使用 Docker 或 CI/CD${NC}"
            else
                build_macos_arm
                echo -e "${YELLOW}💡 提示: 在 macOS Intel 上，只能编译 macOS ARM64 版本${NC}"
            fi
            ;;
        Linux*)
            build_linux
            echo -e "${YELLOW}💡 提示: 在 Linux 上，只能编译 Linux 版本${NC}"
            echo -e "${YELLOW}💡 要编译其他平台，请使用 Docker 或 CI/CD${NC}"
            ;;
        CYGWIN*|MINGW*|MSYS*)
            build_windows
            echo -e "${YELLOW}💡 提示: 在 Windows 上，只能编译 Windows 版本${NC}"
            echo -e "${YELLOW}💡 要编译其他平台，请使用 Docker 或 CI/CD${NC}"
            ;;
        *)
            echo -e "${RED}❌ 不支持的操作系统: $(uname -s)${NC}"
            exit 1
            ;;
    esac
    
    create_package
    show_results
}

# 运行主函数
main "$@"
