# File 插件交叉编译 Docker 镜像
FROM rust:1.75-slim

# 安装必要的工具
RUN apt-get update && apt-get install -y \
    gcc \
    g++ \
    make \
    pkg-config \
    libssl-dev \
    musl-tools \
    mingw-w64 \
    zip \
    && rm -rf /var/lib/apt/lists/*

# 安装 Rust 目标平台
RUN rustup target add x86_64-pc-windows-gnu \
    && rustup target add aarch64-apple-darwin \
    && rustup target add x86_64-unknown-linux-gnu \
    && rustup target add x86_64-unknown-linux-musl

# 设置工作目录
WORKDIR /workspace

# 复制项目文件
COPY . .

# 创建编译脚本
RUN cat > build-all.sh << 'EOF'
#!/bin/bash
set -e

echo "🚀 开始交叉编译 File 插件..."

# 编译 Windows x64
echo "🪟 编译 Windows x64..."
export CC_x86_64_pc_windows_gnu=x86_64-w64-mingw32-gcc
export CXX_x86_64_pc_windows_gnu=x86_64-w64-mingw32-g++
export AR_x86_64_pc_windows_gnu=x86_64-w64-mingw32-ar
cargo build --release --target x86_64-pc-windows-gnu

# 编译 Linux x64 (musl)
echo "🐧 编译 Linux x64 (musl)..."
export CC_x86_64_unknown_linux_musl=musl-gcc
cargo build --release --target x86_64-unknown-linux-musl

# 编译 macOS ARM64 (需要 macOS SDK，这里跳过)
echo "🍎 macOS ARM64 编译需要 macOS SDK，跳过..."

# 创建分发目录
mkdir -p dist
cp target/x86_64-pc-windows-gnu/release/libfile.dll dist/
cp target/x86_64-unknown-linux-musl/release/libfile.so dist/

echo "✅ 编译完成！"
ls -la dist/
EOF

RUN chmod +x build-all.sh

# 设置默认命令
CMD ["./build-all.sh"]
