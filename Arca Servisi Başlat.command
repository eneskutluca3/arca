#!/bin/bash
# Çift tıklayınca Arca yerleştirme servisini başlatır (Terminal açılır). Durdurmak: Control + C
cd "$(dirname "$0")/server" && bash run_server.sh
