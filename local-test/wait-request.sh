#!/usr/bin/env bash
# 하위 에이전트(AI 역할)가 쓰는 도구: 다음 AI 요청이 올 때까지 기다렸다가 내용을 보여 줘요.
#   REQUEST <id>          요청 번호
#   ANSWER_FILE <경로>    답(JSON)을 쓸 파일
#   {요청 JSON}           task, input, materials, answer_format
# 기다리는 시간 안에 요청이 없으면 NO_REQUEST, 서버가 꺼졌으면 STOP 을 보여 줘요.
Q="$(cd "$(dirname "$0")" && pwd)/queue"
mkdir -p "$Q/requests" "$Q/working" "$Q/answers"
end=$(( $(date +%s) + ${1:-540} ))
while [ "$(date +%s)" -lt "$end" ]; do
  if [ -f "$Q/STOP" ]; then echo "STOP"; exit 0; fi
  f=$(ls -1 "$Q/requests/"*.json 2>/dev/null | head -1)
  if [ -n "$f" ]; then
    id=$(basename "$f" .json)
    if mv "$f" "$Q/working/$id.json" 2>/dev/null; then
      echo "REQUEST $id"
      echo "ANSWER_FILE $(cygpath -m "$Q/answers/$id.json" 2>/dev/null || echo "$Q/answers/$id.json")"
      cat "$Q/working/$id.json"
      echo
      exit 0
    fi
  fi
  sleep 1
done
echo "NO_REQUEST"
