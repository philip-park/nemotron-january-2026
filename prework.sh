#!/bin/bash
set -e

# 1. 경로 설정
#export REPO_DIR="$HOME/work/nemotron-january-2026"
export REPO_DIR="$(pwd)"
export APP_DIR="$REPO_DIR/app"
export VENV_PATH="$REPO_DIR/.venv"

echo "Creating directory structure..."
mkdir -p "$APP_DIR/gguf_models" "$APP_DIR/models"

# 2. 가상 환경 및 패키지 설치 (강제 재설치 포함)
echo "Setting up Python virtual environment..."
echo "VENDPATH: $VENV_PATH"
if [ ! -d "$VENV_PATH" ]; then
    python3 -m venv "$VENV_PATH"
fi

# 가상 환경의 pip 자체를 먼저 업데이트한 후 패키지 설치
"$VENV_PATH/bin/pip" install -U pip
"$VENV_PATH/bin/pip" install -U huggingface_hub[cli]

# 3. Nemotron 및 Kokoro 이미지 빌드 (기존 로직 동일)
echo "Building Nemotron-s2s image..."
cd "$REPO_DIR"
docker build -t nemotron-s2s -f Dockerfile.intel .

echo "Setting up Kokoro TTS (philip-park)..."
KOKORO_PATH="$REPO_DIR/Kokoro-FastAPI"
if [ -d "$KOKORO_PATH" ]; then rm -rf "$KOKORO_PATH"; fi
git clone  https://github.com/philip-park/Kokoro-FastAPI.git "$KOKORO_PATH"
cd "$KOKORO_PATH"
git checkout ia
docker build -t kokoro-fastapi-xpu -f docker/xpu/Dockerfile . || docker build -t kokoro-fastapi-xpu -f Dockerfile .

# 4. 모델 다운로드 (가상 환경 활성화 후 직접 실행)
cd "$APP_DIR"
HF_TOKEN="your_huggingface_token_here" # <--- 실제 토큰 입력

echo "Downloading models..."
# 가상 환경을 활성화하여 PATH를 확보한 상태에서 실행
echo "$VENV_PATH/bin/activate"
source "$VENV_PATH/bin/activate"

# 만약 여기서도 huggingface-cli를 못 찾으면 pip install이 실패한 것입니다.
/home/luna/work/.env/bin/hf download bartowski/Qwen2.5-7B-Instruct-GGUF \
    --include Qwen2.5-7B-Instruct-Q4_K_S.gguf \
    --local-dir ./gguf_models \
    --token "$HF_TOKEN"
 
/home/luna/work/.env/bin/hf download nvidia/nemotron-speech-streaming-en-0.6b \
    --local-dir ./models \
    --token "$HF_TOKEN"

deactivate
echo "Prework complete!"

