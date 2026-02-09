#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""使用本地 Whisper-large-v3 模型进行语音转文字"""

import whisper

# 本地模型路径
MODEL_PATH = '/Users/bolin/Documents/AI/modelScope/iic-Whisper-large-v3/large-v3.pt'

# 音频文件路径
AUDIO_FILE = '/Users/bolin/Documents/AI/liuWei/VtoV.wav'

# 输出文件路径
OUTPUT_FILE = '/Users/bolin/Documents/AI/liuWei/VtoV_transcript.txt'

print("正在加载模型...")
model = whisper.load_model(MODEL_PATH)

print("正在识别音频...")
result = model.transcribe(AUDIO_FILE, language='zh', verbose=True)

text = result['text']

print("\n识别结果：")
print("-" * 50)
print(text)
print("-" * 50)

# 保存到文件
with open(OUTPUT_FILE, 'w', encoding='utf-8') as f:
    f.write(text)

print(f"\n结果已保存到: {OUTPUT_FILE}")
