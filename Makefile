# Makefile for llama.cpp web server
# Configured with Metal GPU backend for Apple Silicon

# Model configuration
MODEL_PATH = $(HOME)/Library/Caches/llama.cpp/ggml-org_gemma-3-1b-it-GGUF_gemma-3-1b-it-Q4_K_M.gguf

# Server configuration
PORT = 8080
HOST = 0.0.0.0
CTX_SIZE = 4096
N_PARALLEL = 4
GPU_LAYERS = -1

# Server binary
LLAMA_SERVER = llama-server

# PID file for tracking server process
PID_FILE = .llama-server.pid

.PHONY: help start stop status restart logs clean test sync-docs

help:
	@echo "Llama.cpp Web Server - Makefile Commands"
	@echo "=========================================="
	@echo "  make start      - Start the llama web server with Metal GPU backend"
	@echo "  make stop       - Stop the running server"
	@echo "  make status     - Check if server is running"
	@echo "  make restart    - Restart the server"
	@echo "  make logs       - View server logs (tail -f)"
	@echo "  make test       - Test the server with a sample request"
	@echo "  make clean      - Clean up logs and PID files"
	@echo "  make sync-docs  - Sync llms.txt from Context7"
	@echo ""
	@echo "Configuration:"
	@echo "  Model:    $(MODEL_PATH)"
	@echo "  Port:     $(PORT)"
	@echo "  Backend:  Metal (Apple Silicon GPU)"
	@echo "  Context:  $(CTX_SIZE) tokens"
	@echo "  Parallel: $(N_PARALLEL) users"

start:
	@if [ -f $(PID_FILE) ] && kill -0 $$(cat $(PID_FILE)) 2>/dev/null; then \
		echo "❌ Server is already running (PID: $$(cat $(PID_FILE)))"; \
		exit 1; \
	fi
	@echo "🚀 Starting llama-server with Metal GPU backend..."
	@echo "   Model: $(MODEL_PATH)"
	@echo "   URL:   http://$(HOST):$(PORT)"
	@$(LLAMA_SERVER) \
		-m $(MODEL_PATH) \
		--host $(HOST) \
		--port $(PORT) \
		-c $(CTX_SIZE) \
		-np $(N_PARALLEL) \
		-ngl $(GPU_LAYERS) \
		--log-disable \
		> llama-server.log 2>&1 & \
	echo $$! > $(PID_FILE)
	@sleep 2
	@if kill -0 $$(cat $(PID_FILE)) 2>/dev/null; then \
		echo "✅ Server started successfully!"; \
		echo "   PID: $$(cat $(PID_FILE))"; \
		echo "   Web UI: http://localhost:$(PORT)"; \
		echo "   API:    http://localhost:$(PORT)/v1/chat/completions"; \
	else \
		echo "❌ Server failed to start. Check llama-server.log"; \
		rm -f $(PID_FILE); \
		exit 1; \
	fi

stop:
	@if [ ! -f $(PID_FILE) ]; then \
		echo "❌ No PID file found. Server may not be running."; \
		exit 1; \
	fi
	@if kill -0 $$(cat $(PID_FILE)) 2>/dev/null; then \
		echo "🛑 Stopping llama-server (PID: $$(cat $(PID_FILE)))..."; \
		kill $$(cat $(PID_FILE)); \
		rm -f $(PID_FILE); \
		echo "✅ Server stopped."; \
	else \
		echo "❌ Server process not found. Cleaning up PID file."; \
		rm -f $(PID_FILE); \
	fi

status:
	@if [ -f $(PID_FILE) ] && kill -0 $$(cat $(PID_FILE)) 2>/dev/null; then \
		echo "✅ Server is running (PID: $$(cat $(PID_FILE)))"; \
		echo "   Web UI: http://localhost:$(PORT)"; \
		echo "   API:    http://localhost:$(PORT)/v1/chat/completions"; \
	else \
		echo "❌ Server is not running"; \
		[ -f $(PID_FILE) ] && rm -f $(PID_FILE); \
	fi

restart: stop
	@sleep 1
	@$(MAKE) start

logs:
	@if [ ! -f llama-server.log ]; then \
		echo "❌ No log file found."; \
		exit 1; \
	fi
	@echo "📋 Tailing server logs (Ctrl+C to exit)..."
	@tail -f llama-server.log

test:
	@echo "🧪 Testing server connection..."
	@curl -s http://localhost:$(PORT)/health > /dev/null && \
		echo "✅ Server is responding!" || \
		echo "❌ Server is not responding"
	@echo ""
	@echo "🧪 Sending test chat completion request..."
	@curl -s http://localhost:$(PORT)/v1/chat/completions \
		-H "Content-Type: application/json" \
		-d '{ \
			"model": "gemma-3-1b-it", \
			"messages": [{"role": "user", "content": "Say hello!"}], \
			"max_tokens": 50, \
			"temperature": 0.7 \
		}' | python3 -m json.tool 2>/dev/null || \
		echo "❌ Request failed or invalid JSON response"

clean:
	@echo "🧹 Cleaning up logs and PID files..."
	@rm -f llama-server.log $(PID_FILE)
	@echo "✅ Cleanup complete."

# Advanced targets
info:
	@echo "System Information:"
	@echo "===================="
	@llama-server --list-devices 2>&1 | grep -A 10 "Available devices"

benchmark:
	@echo "🔍 Running benchmark with the loaded model..."
	@llama-bench -m $(MODEL_PATH)

# Documentation sync
LLMS_TXT_URL = https://context7.com/ggml-org/llama.cpp/llms.txt

sync-docs:
	@echo "📥 Syncing llms.txt from Context7..."
	@if [ -f llms.txt ]; then \
		cp llms.txt llms.txt.backup; \
		echo "   Backup created: llms.txt.backup"; \
	fi
	@curl -fsSL $(LLMS_TXT_URL) -o llms.txt && \
		echo "✅ Successfully synced llms.txt" || \
		(echo "❌ Failed to sync llms.txt" && [ -f llms.txt.backup ] && mv llms.txt.backup llms.txt && exit 1)
	@rm -f llms.txt.backup
