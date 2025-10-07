#!/bin/bash
# 自动更新 requirements.txt 的脚本

# 检查是否在 sys3 环境中
if [[ "$CONDA_DEFAULT_ENV" == "sys3" ]]; then
    pip freeze > /Users/maymaymei/coding/system3/requirements.txt
    echo "✓ requirements.txt 已更新"
fi
