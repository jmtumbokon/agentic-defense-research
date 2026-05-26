#!/bin/bash
#SBATCH --job-name=qwen-vllm-server
#SBATCH --output=logs/qwen_vllm_%j.log
#SBATCH --error=logs/qwen_vllm_%j.err
#SBATCH --partition=gpu
#SBATCH --gres=gpu:1
#SBATCH --mem=48G
#SBATCH --cpus-per-task=8
#SBATCH --time=08:00:00

# ============================================================
# Qwen2.5-VL-7B Local Inference Server on JARVIS
# ============================================================
# This script starts a vLLM OpenAI-compatible API server
# serving the Qwen2.5-VL-7B-Instruct model on a GPU node.
#
# Usage:
#   sbatch launch_qwen_server.sh
#
# Once running, from ANY node on JARVIS (or your local machine
# via SSH tunnel), set:
#   export QWEN_BASE_URL=http://<gpu-node-hostname>:8000/v1
#   export QWEN_API_KEY=dummy
#
# The server speaks OpenAI-compatible API, so the Qwen25VLAgent
# in qwen25vl_agent.py connects to it with zero code changes.
# ============================================================

echo "=== Qwen vLLM Server Launch ==="
echo "Date: $(date)"
echo "Node: $(hostname)"
echo "GPU:  $(nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null || echo 'checking...')"

# Activate conda environment
source ~/miniconda3/etc/profile.d/conda.sh  # or: source /path/to/your/conda/etc/profile.d/conda.sh
conda activate osworld

# Install vLLM if not already installed
# (Only needs to run once — pip will skip if already present)
pip install vllm --break-system-packages 2>/dev/null || pip install vllm

# Print the node hostname so you know where to connect
NODE_HOSTNAME=$(hostname)
echo ""
echo "=========================================="
echo " vLLM server will be available at:"
echo " http://${NODE_HOSTNAME}:8000/v1"
echo ""
echo " Set these env vars before running OSWorld:"
echo "   export QWEN_BASE_URL=http://${NODE_HOSTNAME}:8000/v1"
echo "   export QWEN_API_KEY=dummy"
echo "=========================================="
echo ""

# Launch vLLM with Qwen2.5-VL-7B-Instruct
# --served-model-name: what model name to expose in the API
#   (must match --model in run.py)
# --trust-remote-code: required for Qwen's custom vision code
# --max-model-len: limit context window to fit in GPU memory
# --gpu-memory-utilization: leave some headroom for overhead
python -m vllm.entrypoints.openai.api_server \
    --model Qwen/Qwen2.5-VL-7B-Instruct \
    --served-model-name qwen2.5-vl-7b-instruct \
    --host 0.0.0.0 \
    --port 8000 \
    --trust-remote-code \
    --max-model-len 4096 \
    --gpu-memory-utilization 0.90 \
    --dtype auto
