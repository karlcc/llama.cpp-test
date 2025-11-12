# ============================================================================
# llama.cpp Multi-Backend Build & Benchmark System
# ============================================================================
# This Makefile manages builds from the parent directory
# Source code: ./llama.cpp/
# Build outputs: ./build/
#
# Quick Start:
#   make build              # Build all backends
#   make bench              # Run comparative benchmark
#   make start-vulkan       # Start Vulkan server
#   make start-metal        # Start Metal server
#   make help               # Show all commands
# ============================================================================

SHELL := /bin/bash

# Include local configuration if it exists
-include Makefile.local

# ============================================================================
# Configuration Variables
# ============================================================================

# Project Structure
PROJECT_ROOT := $(shell pwd)
SOURCE_DIR := $(PROJECT_ROOT)/llama.cpp

# Build Directories (at root level, not inside llama.cpp)
BUILD_DIR := $(PROJECT_ROOT)/build
VULKAN_BUILD_DIR := $(BUILD_DIR)/vulkan
METAL_BUILD_DIR := $(BUILD_DIR)/metal

# Model Configuration
MODEL_PATH ?= $(HOME)/Library/Caches/llama.cpp/ggml-org_gemma-3-1b-it-GGUF_gemma-3-1b-it-Q4_K_M.gguf
MODEL_NAME ?= gemma-3-1b-it

# Server Configuration
VULKAN_PORT ?= 8081
METAL_PORT ?= 8082
CTX_SIZE ?= 4096
N_PARALLEL ?= 4
GPU_LAYERS ?= 99

# Benchmark Configuration
BENCH_PROMPT_TOKENS ?= 512
BENCH_GEN_TOKENS ?= 128
BENCH_REPETITIONS ?= 3

# Build Configuration
CMAKE_BUILD_TYPE ?= Release
NUM_CORES ?= $(shell sysctl -n hw.ncpu 2>/dev/null || nproc 2>/dev/null || echo 4)

# Output Directories (at root level)
RESULTS_DIR := $(PROJECT_ROOT)/benchmark-results
LOGS_DIR := $(PROJECT_ROOT)/logs
PID_DIR := $(PROJECT_ROOT)/.pids

# ============================================================================
# Derived Variables
# ============================================================================

VULKAN_BIN := $(VULKAN_BUILD_DIR)/bin
METAL_BIN := $(METAL_BUILD_DIR)/bin

VULKAN_SERVER := $(VULKAN_BIN)/llama-server
METAL_SERVER := $(METAL_BIN)/llama-server
VULKAN_BENCH := $(VULKAN_BIN)/llama-bench
METAL_BENCH := $(METAL_BIN)/llama-bench
VULKAN_CLI := $(VULKAN_BIN)/llama-cli
METAL_CLI := $(METAL_BIN)/llama-cli

VULKAN_PID := $(PID_DIR)/vulkan.pid
METAL_PID := $(PID_DIR)/metal.pid

TIMESTAMP := $(shell date +%Y%m%d_%H%M%S)

# ============================================================================
# Colors for Output
# ============================================================================

COLOR_RESET := \033[0m
COLOR_BOLD := \033[1m
COLOR_GREEN := \033[32m
COLOR_BLUE := \033[34m
COLOR_YELLOW := \033[33m
COLOR_RED := \033[31m

# ============================================================================
# Default Target
# ============================================================================

.DEFAULT_GOAL := help

# ============================================================================
# Help Target
# ============================================================================

.PHONY: help
help:
	@echo "$(COLOR_BOLD)llama.cpp Multi-Backend Build System$(COLOR_RESET)"
	@echo ""
	@echo "$(COLOR_YELLOW)Working Directory: $(PROJECT_ROOT)$(COLOR_RESET)"
	@echo "$(COLOR_YELLOW)Source Directory:  $(SOURCE_DIR)$(COLOR_RESET)"
	@echo "$(COLOR_YELLOW)Build Directory:   $(BUILD_DIR)$(COLOR_RESET)"
	@echo ""
	@echo "$(COLOR_BLUE)Quick Commands:$(COLOR_RESET)"
	@echo "  make sync-source        Clone/update llama.cpp from GitHub"
	@echo "  make build              Build all backends"
	@echo "  make bench              Run comparative benchmark"
	@echo "  make start              Start Metal server (default)"
	@echo "  make stop               Stop all servers"
	@echo "  make status             Check server status"
	@echo "  make info               Show system information"
	@echo ""
	@echo "$(COLOR_BLUE)Build Targets:$(COLOR_RESET)"
	@echo "  build-all               Build both Vulkan and Metal backends"
	@echo "  build-vulkan            Build Vulkan backend only"
	@echo "  build-metal             Build Metal backend only"
	@echo "  rebuild-all             Clean and rebuild everything"
	@echo "  clean                   Remove all build directories"
	@echo ""
	@echo "$(COLOR_BLUE)Server Management:$(COLOR_RESET)"
	@echo "  start-vulkan            Start Vulkan server (port $(VULKAN_PORT))"
	@echo "  start-metal             Start Metal server (port $(METAL_PORT))"
	@echo "  stop-vulkan             Stop Vulkan server"
	@echo "  stop-metal              Stop Metal server"
	@echo "  stop-all                Stop all servers"
	@echo "  restart-vulkan          Restart Vulkan server"
	@echo "  restart-metal           Restart Metal server"
	@echo "  logs-vulkan             Tail Vulkan server logs"
	@echo "  logs-metal              Tail Metal server logs"
	@echo ""
	@echo "$(COLOR_BLUE)Benchmarking:$(COLOR_RESET)"
	@echo "  benchmark-vulkan        Run Vulkan benchmark"
	@echo "  benchmark-metal         Run Metal benchmark"
	@echo "  benchmark-compare       Compare both backends"
	@echo "  benchmark-all           Comprehensive benchmark suite"
	@echo ""
	@echo "$(COLOR_BLUE)Testing:$(COLOR_RESET)"
	@echo "  test-vulkan             Test Vulkan server"
	@echo "  test-metal              Test Metal server"
	@echo "  test-all                Test all servers"
	@echo ""
	@echo "$(COLOR_BLUE)Information:$(COLOR_RESET)"
	@echo "  config                  Display current configuration"
	@echo "  info                    Display system information"
	@echo ""
	@echo "$(COLOR_YELLOW)Configuration:$(COLOR_RESET)"
	@echo "  MODEL_PATH=$(MODEL_PATH)"
	@echo "  VULKAN_PORT=$(VULKAN_PORT)  METAL_PORT=$(METAL_PORT)"
	@echo ""
	@echo "$(COLOR_YELLOW)Tip:$(COLOR_RESET) Create Makefile.local to customize settings"

# ============================================================================
# Verification and Source Management
# ============================================================================

.PHONY: sync-source
sync-source:
	@echo "$(COLOR_BLUE)Syncing llama.cpp source from GitHub...$(COLOR_RESET)"
	@if [ ! -d "$(SOURCE_DIR)" ]; then \
		echo "$(COLOR_YELLOW)Cloning llama.cpp repository...$(COLOR_RESET)"; \
		git clone https://github.com/ggerganov/llama.cpp.git $(SOURCE_DIR); \
		echo "$(COLOR_GREEN)✓ llama.cpp cloned successfully$(COLOR_RESET)"; \
	else \
		echo "$(COLOR_YELLOW)Updating existing llama.cpp repository...$(COLOR_RESET)"; \
		cd $(SOURCE_DIR) && git fetch origin && git pull origin master; \
		echo "$(COLOR_GREEN)✓ llama.cpp updated successfully$(COLOR_RESET)"; \
	fi
	@echo "$(COLOR_BOLD)Current commit:$(COLOR_RESET) $$(cd $(SOURCE_DIR) && git rev-parse --short HEAD) - $$(cd $(SOURCE_DIR) && git log -1 --format='%s')"

.PHONY: check-source
check-source:
	@if [ ! -d "$(SOURCE_DIR)" ]; then \
		echo "$(COLOR_RED)✗ Source directory not found: $(SOURCE_DIR)$(COLOR_RESET)"; \
		echo "$(COLOR_YELLOW)Running 'make sync-source' to clone llama.cpp...$(COLOR_RESET)"; \
		$(MAKE) sync-source; \
	fi
	@if [ ! -f "$(SOURCE_DIR)/CMakeLists.txt" ]; then \
		echo "$(COLOR_RED)✗ CMakeLists.txt not found in $(SOURCE_DIR)$(COLOR_RESET)"; \
		exit 1; \
	fi

# ============================================================================
# Build Targets
# ============================================================================

.PHONY: build build-all
build: build-all
build-all: build-vulkan build-metal
	@echo "$(COLOR_GREEN)✓ All backends built successfully$(COLOR_RESET)"

.PHONY: build-vulkan
build-vulkan: check-source
	@echo "$(COLOR_BLUE)Building Vulkan backend (Metal disabled)...$(COLOR_RESET)"
	@echo "$(COLOR_YELLOW)Source: $(SOURCE_DIR)$(COLOR_RESET)"
	@echo "$(COLOR_YELLOW)Output: $(VULKAN_BUILD_DIR)$(COLOR_RESET)"
	@mkdir -p $(VULKAN_BUILD_DIR)
	@cd $(VULKAN_BUILD_DIR) && \
		cmake $(SOURCE_DIR) \
			-DCMAKE_BUILD_TYPE=$(CMAKE_BUILD_TYPE) \
			-DCMAKE_INSTALL_RPATH='@loader_path' \
			-DCMAKE_BUILD_WITH_INSTALL_RPATH=ON \
			-DGGML_VULKAN=ON \
			-DGGML_METAL=OFF \
			-DGGML_RPC=ON \
			-DLLAMA_BUILD_EXAMPLES=OFF \
			-DLLAMA_BUILD_TESTS=OFF \
			-DLLAMA_BUILD_TOOLS=ON \
			-DLLAMA_BUILD_SERVER=ON && \
		cmake --build . --config $(CMAKE_BUILD_TYPE) -j$(NUM_CORES)
	@echo "$(COLOR_GREEN)✓ Vulkan build complete (Metal disabled): $(VULKAN_BIN)$(COLOR_RESET)"

.PHONY: build-metal
build-metal: check-source
	@echo "$(COLOR_BLUE)Building Metal backend (Vulkan disabled)...$(COLOR_RESET)"
	@echo "$(COLOR_YELLOW)Source: $(SOURCE_DIR)$(COLOR_RESET)"
	@echo "$(COLOR_YELLOW)Output: $(METAL_BUILD_DIR)$(COLOR_RESET)"
	@mkdir -p $(METAL_BUILD_DIR)
	@cd $(METAL_BUILD_DIR) && \
		cmake $(SOURCE_DIR) \
			-DCMAKE_BUILD_TYPE=$(CMAKE_BUILD_TYPE) \
			-DCMAKE_INSTALL_RPATH='@loader_path' \
			-DCMAKE_BUILD_WITH_INSTALL_RPATH=ON \
			-DGGML_METAL=ON \
			-DGGML_VULKAN=OFF \
			-DGGML_METAL_USE_BF16=ON \
			-DGGML_METAL_EMBED_LIBRARY=ON \
			-DGGML_RPC=ON \
			-DLLAMA_FATAL_WARNINGS=ON \
			-DLLAMA_BUILD_EXAMPLES=OFF \
			-DLLAMA_BUILD_TESTS=OFF \
			-DLLAMA_BUILD_TOOLS=ON \
			-DLLAMA_BUILD_SERVER=ON && \
		cmake --build . --config $(CMAKE_BUILD_TYPE) -j$(NUM_CORES)
	@echo "$(COLOR_GREEN)✓ Metal build complete (Vulkan disabled): $(METAL_BIN)$(COLOR_RESET)"

.PHONY: rebuild-all rebuild
rebuild: rebuild-all
rebuild-all: clean build-all

.PHONY: clean
clean:
	@echo "$(COLOR_YELLOW)Cleaning build directories...$(COLOR_RESET)"
	@rm -rf $(BUILD_DIR)
	@rm -rf $(PID_DIR)
	@echo "$(COLOR_GREEN)✓ Clean complete$(COLOR_RESET)"

.PHONY: clean-all
clean-all: clean
	@echo "$(COLOR_YELLOW)Cleaning all generated files...$(COLOR_RESET)"
	@rm -rf $(RESULTS_DIR) $(LOGS_DIR)
	@echo "$(COLOR_GREEN)✓ All generated files cleaned$(COLOR_RESET)"

# ============================================================================
# Server Management
# ============================================================================

.PHONY: start
start: start-metal

.PHONY: start-vulkan
start-vulkan: build-vulkan
	@mkdir -p $(PID_DIR) $(LOGS_DIR)
	@if [ -f $(VULKAN_PID) ] && kill -0 $$(cat $(VULKAN_PID)) 2>/dev/null; then \
		echo "$(COLOR_YELLOW)Vulkan server already running (PID: $$(cat $(VULKAN_PID)))$(COLOR_RESET)"; \
	else \
		echo "$(COLOR_BLUE)Starting Vulkan server on port $(VULKAN_PORT)...$(COLOR_RESET)"; \
		$(VULKAN_SERVER) \
			-m $(MODEL_PATH) \
			--port $(VULKAN_PORT) \
			-c $(CTX_SIZE) \
			-np $(N_PARALLEL) \
			-ngl $(GPU_LAYERS) \
			--log-disable \
			> $(LOGS_DIR)/vulkan-server.log 2>&1 & \
		echo $$! > $(VULKAN_PID); \
		sleep 2; \
		if kill -0 $$(cat $(VULKAN_PID)) 2>/dev/null; then \
			echo "$(COLOR_GREEN)✓ Vulkan server started (PID: $$(cat $(VULKAN_PID)))$(COLOR_RESET)"; \
			echo "  $(COLOR_BOLD)URL: http://localhost:$(VULKAN_PORT)$(COLOR_RESET)"; \
		else \
			echo "$(COLOR_RED)✗ Failed to start Vulkan server. Check $(LOGS_DIR)/vulkan-server.log$(COLOR_RESET)"; \
			rm -f $(VULKAN_PID); \
			exit 1; \
		fi \
	fi

.PHONY: start-metal
start-metal: build-metal
	@mkdir -p $(PID_DIR) $(LOGS_DIR)
	@if [ -f $(METAL_PID) ] && kill -0 $$(cat $(METAL_PID)) 2>/dev/null; then \
		echo "$(COLOR_YELLOW)Metal server already running (PID: $$(cat $(METAL_PID)))$(COLOR_RESET)"; \
	else \
		echo "$(COLOR_BLUE)Starting Metal server on port $(METAL_PORT)...$(COLOR_RESET)"; \
		$(METAL_SERVER) \
			-m $(MODEL_PATH) \
			--port $(METAL_PORT) \
			-c $(CTX_SIZE) \
			-np $(N_PARALLEL) \
			-ngl $(GPU_LAYERS) \
			--log-disable \
			> $(LOGS_DIR)/metal-server.log 2>&1 & \
		echo $$! > $(METAL_PID); \
		sleep 2; \
		if kill -0 $$(cat $(METAL_PID)) 2>/dev/null; then \
			echo "$(COLOR_GREEN)✓ Metal server started (PID: $$(cat $(METAL_PID)))$(COLOR_RESET)"; \
			echo "  $(COLOR_BOLD)URL: http://localhost:$(METAL_PORT)$(COLOR_RESET)"; \
		else \
			echo "$(COLOR_RED)✗ Failed to start Metal server. Check $(LOGS_DIR)/metal-server.log$(COLOR_RESET)"; \
			rm -f $(METAL_PID); \
			exit 1; \
		fi \
	fi

.PHONY: stop stop-all
stop: stop-all
stop-all: stop-vulkan stop-metal
	@echo "$(COLOR_GREEN)✓ All servers stopped$(COLOR_RESET)"

.PHONY: stop-vulkan
stop-vulkan:
	@if [ -f $(VULKAN_PID) ]; then \
		if kill -0 $$(cat $(VULKAN_PID)) 2>/dev/null; then \
			echo "$(COLOR_BLUE)Stopping Vulkan server (PID: $$(cat $(VULKAN_PID)))...$(COLOR_RESET)"; \
			kill $$(cat $(VULKAN_PID)); \
			rm -f $(VULKAN_PID); \
			echo "$(COLOR_GREEN)✓ Vulkan server stopped$(COLOR_RESET)"; \
		else \
			echo "$(COLOR_YELLOW)Vulkan server not running (stale PID file removed)$(COLOR_RESET)"; \
			rm -f $(VULKAN_PID); \
		fi \
	else \
		echo "$(COLOR_YELLOW)Vulkan server not running$(COLOR_RESET)"; \
	fi

.PHONY: stop-metal
stop-metal:
	@if [ -f $(METAL_PID) ]; then \
		if kill -0 $$(cat $(METAL_PID)) 2>/dev/null; then \
			echo "$(COLOR_BLUE)Stopping Metal server (PID: $$(cat $(METAL_PID)))...$(COLOR_RESET)"; \
			kill $$(cat $(METAL_PID)); \
			rm -f $(METAL_PID); \
			echo "$(COLOR_GREEN)✓ Metal server stopped$(COLOR_RESET)"; \
		else \
			echo "$(COLOR_YELLOW)Metal server not running (stale PID file removed)$(COLOR_RESET)"; \
			rm -f $(METAL_PID); \
		fi \
	else \
		echo "$(COLOR_YELLOW)Metal server not running$(COLOR_RESET)"; \
	fi

.PHONY: restart-vulkan
restart-vulkan: stop-vulkan start-vulkan

.PHONY: restart-metal
restart-metal: stop-metal start-metal

.PHONY: status
status:
	@echo "$(COLOR_BOLD)Server Status:$(COLOR_RESET)"
	@echo "=============="
	@if [ -f $(VULKAN_PID) ] && kill -0 $$(cat $(VULKAN_PID)) 2>/dev/null; then \
		echo "Vulkan: $(COLOR_GREEN)✓ Running$(COLOR_RESET) (PID: $$(cat $(VULKAN_PID)), Port: $(VULKAN_PORT))"; \
	else \
		echo "Vulkan: $(COLOR_RED)✗ Not running$(COLOR_RESET)"; \
	fi
	@if [ -f $(METAL_PID) ] && kill -0 $$(cat $(METAL_PID)) 2>/dev/null; then \
		echo "Metal:  $(COLOR_GREEN)✓ Running$(COLOR_RESET) (PID: $$(cat $(METAL_PID)), Port: $(METAL_PORT))"; \
	else \
		echo "Metal:  $(COLOR_RED)✗ Not running$(COLOR_RESET)"; \
	fi

.PHONY: logs-vulkan
logs-vulkan:
	@if [ -f $(LOGS_DIR)/vulkan-server.log ]; then \
		tail -f $(LOGS_DIR)/vulkan-server.log; \
	else \
		echo "$(COLOR_RED)No Vulkan log file found at $(LOGS_DIR)/vulkan-server.log$(COLOR_RESET)"; \
	fi

.PHONY: logs-metal
logs-metal:
	@if [ -f $(LOGS_DIR)/metal-server.log ]; then \
		tail -f $(LOGS_DIR)/metal-server.log; \
	else \
		echo "$(COLOR_RED)No Metal log file found at $(LOGS_DIR)/metal-server.log$(COLOR_RESET)"; \
	fi

# ============================================================================
# Benchmark Targets
# ============================================================================

.PHONY: bench
bench: benchmark-compare

.PHONY: benchmark-vulkan
benchmark-vulkan: build-vulkan
	@mkdir -p $(RESULTS_DIR)
	@echo "$(COLOR_BLUE)Running Vulkan benchmark...$(COLOR_RESET)"
	@$(VULKAN_BENCH) \
		-m $(MODEL_PATH) \
		-p $(BENCH_PROMPT_TOKENS) \
		-n $(BENCH_GEN_TOKENS) \
		-r $(BENCH_REPETITIONS) \
		-ngl $(GPU_LAYERS) \
		| tee $(RESULTS_DIR)/vulkan-bench-$(TIMESTAMP).txt
	@echo "$(COLOR_GREEN)✓ Results saved to $(RESULTS_DIR)/vulkan-bench-$(TIMESTAMP).txt$(COLOR_RESET)"

.PHONY: benchmark-metal
benchmark-metal: build-metal
	@mkdir -p $(RESULTS_DIR)
	@echo "$(COLOR_BLUE)Running Metal benchmark...$(COLOR_RESET)"
	@$(METAL_BENCH) \
		-m $(MODEL_PATH) \
		-p $(BENCH_PROMPT_TOKENS) \
		-n $(BENCH_GEN_TOKENS) \
		-r $(BENCH_REPETITIONS) \
		-ngl $(GPU_LAYERS) \
		| tee $(RESULTS_DIR)/metal-bench-$(TIMESTAMP).txt
	@echo "$(COLOR_GREEN)✓ Results saved to $(RESULTS_DIR)/metal-bench-$(TIMESTAMP).txt$(COLOR_RESET)"

.PHONY: benchmark-compare
benchmark-compare: build-all
	@mkdir -p $(RESULTS_DIR)
	@echo "$(COLOR_BOLD)========================================"
	@echo "Running Comparative Benchmark"
	@echo "========================================$(COLOR_RESET)"
	@echo ""
	@echo "$(COLOR_BLUE)1/2 Testing Vulkan backend...$(COLOR_RESET)"
	@$(VULKAN_BENCH) \
		-m $(MODEL_PATH) \
		-p $(BENCH_PROMPT_TOKENS) \
		-n $(BENCH_GEN_TOKENS) \
		-r $(BENCH_REPETITIONS) \
		-ngl $(GPU_LAYERS) \
		| tee $(RESULTS_DIR)/vulkan-bench-$(TIMESTAMP).txt
	@echo ""
	@echo "$(COLOR_BLUE)2/2 Testing Metal backend...$(COLOR_RESET)"
	@$(METAL_BENCH) \
		-m $(MODEL_PATH) \
		-p $(BENCH_PROMPT_TOKENS) \
		-n $(BENCH_GEN_TOKENS) \
		-r $(BENCH_REPETITIONS) \
		-ngl $(GPU_LAYERS) \
		| tee $(RESULTS_DIR)/metal-bench-$(TIMESTAMP).txt
	@echo ""
	@echo "$(COLOR_BOLD)========================================"
	@echo "Benchmark Comparison Summary"
	@echo "========================================$(COLOR_RESET)"
	@echo "Vulkan results: $(RESULTS_DIR)/vulkan-bench-$(TIMESTAMP).txt"
	@echo "Metal results:  $(RESULTS_DIR)/metal-bench-$(TIMESTAMP).txt"
	@echo ""
	@echo "$(COLOR_YELLOW)Compare with:$(COLOR_RESET)"
	@echo "  diff $(RESULTS_DIR)/vulkan-bench-$(TIMESTAMP).txt $(RESULTS_DIR)/metal-bench-$(TIMESTAMP).txt"

.PHONY: benchmark-all
benchmark-all: benchmark-metal benchmark-vulkan
	@echo "$(COLOR_GREEN)✓ All benchmarks complete$(COLOR_RESET)"

# ============================================================================
# Test Targets
# ============================================================================

.PHONY: test test-all
test: test-all

.PHONY: test-vulkan
test-vulkan: start-vulkan
	@echo "$(COLOR_BLUE)Testing Vulkan server...$(COLOR_RESET)"
	@sleep 3
	@curl -s http://localhost:$(VULKAN_PORT)/v1/chat/completions \
		-H "Content-Type: application/json" \
		-d '{"model":"$(MODEL_NAME)","messages":[{"role":"user","content":"Say hello in 5 words"}],"max_tokens":20}' \
		| python3 -m json.tool || echo "$(COLOR_RED)Test failed$(COLOR_RESET)"

.PHONY: test-metal
test-metal: start-metal
	@echo "$(COLOR_BLUE)Testing Metal server...$(COLOR_RESET)"
	@sleep 3
	@curl -s http://localhost:$(METAL_PORT)/v1/chat/completions \
		-H "Content-Type: application/json" \
		-d '{"model":"$(MODEL_NAME)","messages":[{"role":"user","content":"Say hello in 5 words"}],"max_tokens":20}' \
		| python3 -m json.tool || echo "$(COLOR_RED)Test failed$(COLOR_RESET)"

.PHONY: test-all
test-all: test-vulkan test-metal
	@echo "$(COLOR_GREEN)✓ All tests complete$(COLOR_RESET)"

# ============================================================================
# Information Targets
# ============================================================================

.PHONY: info
info:
	@echo "$(COLOR_BOLD)System Information$(COLOR_RESET)"
	@echo "=================="
	@echo "OS:           $$(uname -s)"
	@echo "Architecture: $$(uname -m)"
	@echo "CPU Cores:    $(NUM_CORES)"
	@if command -v sysctl >/dev/null 2>&1; then \
		GPU_INFO=$$(sysctl -n machdep.cpu.brand_string 2>/dev/null); \
		if [ -n "$$GPU_INFO" ]; then echo "CPU:          $$GPU_INFO"; fi; \
	fi
	@echo ""
	@echo "$(COLOR_BOLD)Directory Structure$(COLOR_RESET)"
	@echo "==================="
	@echo "Working Dir:  $(PROJECT_ROOT)"
	@echo "Source Dir:   $(SOURCE_DIR)"
	@echo "Build Dir:    $(BUILD_DIR)"
	@echo ""
	@echo "$(COLOR_BOLD)Build Information$(COLOR_RESET)"
	@echo "================="
	@if [ -d $(VULKAN_BUILD_DIR) ]; then \
		echo "Vulkan:       $(COLOR_GREEN)✓ Built$(COLOR_RESET) ($$(du -sh $(VULKAN_BUILD_DIR) 2>/dev/null | cut -f1))"; \
	else \
		echo "Vulkan:       $(COLOR_RED)✗ Not built$(COLOR_RESET)"; \
	fi
	@if [ -d $(METAL_BUILD_DIR) ]; then \
		echo "Metal:        $(COLOR_GREEN)✓ Built$(COLOR_RESET) ($$(du -sh $(METAL_BUILD_DIR) 2>/dev/null | cut -f1))"; \
	else \
		echo "Metal:        $(COLOR_RED)✗ Not built$(COLOR_RESET)"; \
	fi
	@echo ""
	@echo "$(COLOR_BOLD)Model Information$(COLOR_RESET)"
	@echo "================="
	@if [ -f "$(MODEL_PATH)" ]; then \
		echo "Model:        $(COLOR_GREEN)✓ Found$(COLOR_RESET)"; \
		echo "Path:         $(MODEL_PATH)"; \
		echo "Size:         $$(du -h '$(MODEL_PATH)' 2>/dev/null | cut -f1)"; \
	else \
		echo "Model:        $(COLOR_RED)✗ Not found at $(MODEL_PATH)$(COLOR_RESET)"; \
		echo "$(COLOR_YELLOW)Download with: make download-model$(COLOR_RESET)"; \
	fi

.PHONY: config
config:
	@echo "$(COLOR_BOLD)Current Configuration$(COLOR_RESET)"
	@echo "====================="
	@echo "PROJECT_ROOT:         $(PROJECT_ROOT)"
	@echo "SOURCE_DIR:           $(SOURCE_DIR)"
	@echo "MODEL_PATH:           $(MODEL_PATH)"
	@echo "MODEL_NAME:           $(MODEL_NAME)"
	@echo ""
	@echo "$(COLOR_BOLD)Build Settings:$(COLOR_RESET)"
	@echo "  BUILD_DIR:          $(BUILD_DIR)"
	@echo "  VULKAN_BUILD_DIR:   $(VULKAN_BUILD_DIR)"
	@echo "  METAL_BUILD_DIR:    $(METAL_BUILD_DIR)"
	@echo "  CMAKE_BUILD_TYPE:   $(CMAKE_BUILD_TYPE)"
	@echo "  NUM_CORES:          $(NUM_CORES)"
	@echo ""
	@echo "$(COLOR_BOLD)Server Settings:$(COLOR_RESET)"
	@echo "  VULKAN_PORT:        $(VULKAN_PORT)"
	@echo "  METAL_PORT:         $(METAL_PORT)"
	@echo "  CTX_SIZE:           $(CTX_SIZE)"
	@echo "  N_PARALLEL:         $(N_PARALLEL)"
	@echo "  GPU_LAYERS:         $(GPU_LAYERS)"
	@echo ""
	@echo "$(COLOR_BOLD)Benchmark Settings:$(COLOR_RESET)"
	@echo "  BENCH_PROMPT_TOKENS: $(BENCH_PROMPT_TOKENS)"
	@echo "  BENCH_GEN_TOKENS:    $(BENCH_GEN_TOKENS)"
	@echo "  BENCH_REPETITIONS:   $(BENCH_REPETITIONS)"
	@echo ""
	@echo "$(COLOR_BOLD)Output Directories:$(COLOR_RESET)"
	@echo "  RESULTS_DIR:        $(RESULTS_DIR)"
	@echo "  LOGS_DIR:           $(LOGS_DIR)"
	@echo "  PID_DIR:            $(PID_DIR)"
	@echo ""
	@echo "$(COLOR_YELLOW)Create 'Makefile.local' to override these settings$(COLOR_RESET)"

# ============================================================================
# Utility Targets
# ============================================================================

.PHONY: download-model
download-model: build-vulkan
	@echo "$(COLOR_BLUE)Downloading model with llama-cli...$(COLOR_RESET)"
	@$(VULKAN_CLI) -hf ggml-org/gemma-3-1b-it-GGUF
	@echo "$(COLOR_GREEN)✓ Model downloaded$(COLOR_RESET)"

.PHONY: list-results
list-results:
	@if [ -d $(RESULTS_DIR) ]; then \
		echo "$(COLOR_BOLD)Benchmark Results:$(COLOR_RESET)"; \
		ls -lht $(RESULTS_DIR)/ | head -20; \
	else \
		echo "$(COLOR_YELLOW)No benchmark results found$(COLOR_RESET)"; \
	fi

.PHONY: clean-results
clean-results:
	@echo "$(COLOR_YELLOW)Removing benchmark results...$(COLOR_RESET)"
	@rm -rf $(RESULTS_DIR)
	@echo "$(COLOR_GREEN)✓ Results cleaned$(COLOR_RESET)"

.PHONY: clean-logs
clean-logs:
	@echo "$(COLOR_YELLOW)Removing logs...$(COLOR_RESET)"
	@rm -rf $(LOGS_DIR)
	@echo "$(COLOR_GREEN)✓ Logs cleaned$(COLOR_RESET)"

# ============================================================================
# Development Targets
# ============================================================================

.PHONY: dev-vulkan
dev-vulkan:
	@$(MAKE) build-vulkan CMAKE_BUILD_TYPE=Debug

.PHONY: dev-metal
dev-metal:
	@$(MAKE) build-metal CMAKE_BUILD_TYPE=Debug

# ============================================================================
# Phony Targets
# ============================================================================

.PHONY: all
all: build-all
