#!/bin/bash

# Integration Test Script for Scraper + SearXNG Setup
# Feature: 001-firecrawl-searxng
# Purpose: Validate end-to-end functionality of searching and parsing websites

set -e

# Configuration Variables
FIRECRAWL_URL="${FIRECRAWL_URL:-http://localhost:3002}"
SEARXNG_URL="${SEARXNG_URL:-http://localhost:8080}"
TARGET_WEBSITE="${TARGET_WEBSITE:-kazinskiy.com}"
TIMEOUT="${TIMEOUT:-30}"
RETRY_COUNT="${RETRY_COUNT:-3}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Metrics
RESPONSE_TIME=0
CONTENT_LENGTH=0
START_TIME=0
END_TIME=0

# Function to print colored output
print_status() {
    local status=$1
    local message=$2
    case $status in
        "PASS")
            echo -e "${GREEN}✓ ${message}${NC}"
            ;;
        "FAIL")
            echo -e "${RED}✗ ${message}${NC}"
            ;;
        "INFO")
            echo -e "${YELLOW}ℹ ${message}${NC}"
            ;;
        *)
            echo -e "${NC}${message}${NC}"
            ;;
    esac
}

# Function to wait for services
wait_for_service() {
    local service_name=$1
    local endpoint=$2
    local max_attempts=30
    local attempt=1

    print_status "INFO" "Waiting for ${service_name} to be healthy..."

    while [ $attempt -le $max_attempts ]; do
        if curl -f -s "${endpoint}" > /dev/null 2>&1; then
            print_status "PASS" "${service_name} health check passed"
            return 0
        fi

        echo -n "."
        sleep 1
        attempt=$((attempt + 1))
    done

    echo ""
    print_status "FAIL" "${service_name} health check failed after ${max_attempts} attempts"
    return 1
}

# Function to perform health check with retry logic
perform_health_check() {
    local service_name=$1
    local endpoint=$2
    local max_retries=$3
    local attempt=1

    while [ $attempt -le $max_retries ]; do
        if curl -f -s "${endpoint}" > /dev/null 2>&1; then
            return 0
        fi

        echo -n "."
        sleep $((attempt * 2))  # Exponential backoff
        attempt=$((attempt + 1))
    done

    return 1
}

# Function to execute search and measure response time
execute_search() {
    local query=$1
    local start_time=$(date +%s%3N)

    print_status "INFO" "Executing search for ${query}..."

    local response=$(curl -X POST "${FIRECRAWL_URL}/v1/search" \
        -H "Content-Type: application/json" \
        -d "{
            \"query\": \"${query}\",
            \"limit\": 5
        }" \
        -s \
        -w "\n%{http_code}\n" \
        --max-time ${TIMEOUT} \
        --connect-timeout 10)

    local exit_code=$?
    local end_time=$(date +%s%3N)
    RESPONSE_TIME=$((end_time - start_time))

    if [ $exit_code -eq 0 ]; then
        echo "$response"
        return 0
    else
        print_status "FAIL" "Search request failed with exit code ${exit_code}"
        return 1
    fi
}

# Function to execute scrape and measure response time
execute_scrape() {
    local url=$1
    local start_time=$(date +%s%3N)

    print_status "INFO" "Scraping URL: ${url}..."

    local response=$(curl -X POST "${FIRECRAWL_URL}/v1/scrape" \
        -H "Content-Type: application/json" \
        -d "{
            \"url\": \"${url}\",
            \"formats\": [\"markdown\"]
        }" \
        -s \
        -w "\n%{http_code}\n" \
        --max-time ${TIMEOUT} \
        --connect-timeout 10)

    local exit_code=$?
    local end_time=$(date +%s%3N)
    RESPONSE_TIME=$((end_time - start_time))

    if [ $exit_code -eq 0 ]; then
        echo "$response"
        return 0
    else
        print_status "FAIL" "Scrape request failed with exit code ${exit_code}"
        return 1
    fi
}

# Function to verify parsed content
verify_content() {
    local response=$1
    local response_code=${response: -3}
    local content=${response%$'\n'*}

    echo ""
    echo "--------- Response Content ---------"
    echo "$content" | head -c 2000  # Limit output to first 2000 chars
    echo ""
    echo "------------------------------------"
    echo ""

    if [ $response_code -eq 200 ]; then
        if echo "$content" | grep -q "success"; then
            CONTENT_LENGTH=${#content}
            print_status "PASS" "Content successfully parsed (${CONTENT_LENGTH} bytes, HTTP: ${response_code})"
            return 0
        else
            print_status "FAIL" "Response does not contain success indicator (HTTP: ${response_code})"
            return 1
        fi
    else
        print_status "FAIL" "HTTP response code: ${response_code}"
        return 1
    fi
}

# Function to report test results
report_results() {
    echo ""
    echo "========================================="
    echo "Test Results"
    echo "========================================="
    echo "Status: ${TEST_STATUS}"
    echo "Response Time: ${RESPONSE_TIME}ms"
    echo "Content Length: ${CONTENT_LENGTH} bytes"
    echo "Target Website: ${TARGET_WEBSITE}"
    echo "========================================="

    if [ "$TEST_STATUS" = "PASSED" ]; then
        print_status "PASS" "Integration test completed successfully"
        exit 0
    else
        print_status "FAIL" "Integration test failed"
        exit 1
    fi
}

# Function to measure performance metrics for search success rate
measure_search_performance() {
    local test_queries=("kazinskiy.com" "example.com" "google.com")
    local success_count=0
    local failure_count=0
    local success_rates=()

    print_status "INFO" "Performance verification: Testing search success rate (SC-004)..."
    echo ""

    for query in "${test_queries[@]}"; do
        print_status "INFO" "Testing search query: ${query}"
        local start_time=$(date +%s%3N)
        local response=$(curl -X POST "${FIRECRAWL_URL}/v1/search" \
            -H "Content-Type: application/json" \
            -d "{
                \"query\": \"${query}\",
                \"limit\": 3
            }" \
            -s \
            -w "\n%{http_code}" \
            --max-time ${TIMEOUT} \
            --connect-timeout 10)

        local exit_code=$?
        local end_time=$(date +%s%3N)
        local response_time=$((end_time - start_time))
        local http_code=${response: -3}
        local content=${response%$'\n'*}

        if [ $exit_code -eq 0 ] && [ $http_code -eq 200 ]; then
            success_count=$((success_count + 1))
            print_status "PASS" "Query '${query}' succeeded in ${response_time}ms"
        else
            failure_count=$((failure_count + 1))
            print_status "FAIL" "Query '${query}' failed (HTTP: ${http_code}, code: ${exit_code})"
        fi
        echo ""
    done

    local total_queries=${#test_queries[@]}
    local success_rate=$((success_count * 100 / total_queries))

    echo ""
    echo "========================================="
    echo "Performance Metrics"
    echo "========================================="
    echo "Total Queries: ${total_queries}"
    echo "Successful Queries: ${success_count}"
    echo "Failed Queries: ${failure_count}"
    echo "Success Rate: ${success_rate}%"
    echo "========================================="

    if [ $success_rate -eq 100 ]; then
        print_status "PASS" "Performance requirement met: 100% success rate achieved"
        return 0
    else
        print_status "FAIL" "Performance requirement not met: ${success_rate}% success rate (required: 100%)"
        return 1
    fi
}

# Function to measure stack startup time
measure_startup_time() {
    print_status "INFO" "Measuring stack startup time (SC-001)..."
    echo ""

    local start_time=$(date +%s%3N)
    local max_attempts=60
    local attempt=1
    local health_passed=false

    while [ $attempt -le $max_attempts ]; do
        if curl -f -s "${FIRECRAWL_URL}/" > /dev/null 2>&1 && \
           curl -f -s "${SEARXNG_URL}/search?q=test" > /dev/null 2>&1; then
            health_passed=true
            break
        fi
        echo -n "."
        sleep 1
        attempt=$((attempt + 1))
    done

    local end_time=$(date +%s%3N)
    local startup_time=$((end_time - start_time))

    echo ""
    echo "========================================="
    echo "Startup Metrics"
    echo "========================================="
    echo "Startup Time: ${startup_time}ms"
    echo "Target: < 60000ms (60 seconds)"
    echo "Status: $([ $health_passed = true ] && echo "✓ PASS" || echo "✗ FAIL")"
    echo "========================================="

    if [ $health_passed = true ] && [ $startup_time -lt 60000 ]; then
        print_status "PASS" "Startup time requirement met: ${startup_time}ms < 60000ms"
        return 0
    else
        print_status "FAIL" "Startup time requirement not met: ${startup_time}ms >= 60000ms"
        return 1
    fi
}

# Function to measure integration test completion time
measure_completion_time() {
    print_status "INFO" "Measuring integration test completion time (SC-005)..."
    echo ""

    local start_time=$(date +%s%3N)
    local test_passed=false

    if wait_for_service "Firecrawl" "${FIRECRAWL_URL}/" && \
       wait_for_service "SearXNG" "${SEARXNG_URL}/search?q=test&format=json"; then
        local search_result=$(execute_search "$TARGET_WEBSITE")
        if verify_content "$search_result"; then
            test_passed=true
        fi
    fi

    local end_time=$(date +%s%3N)
    local completion_time=$((end_time - start_time))

    echo ""
    echo "========================================="
    echo "Completion Time Metrics"
    echo "========================================="
    echo "Completion Time: ${completion_time}ms"
    echo "Target: < 30000ms (30 seconds)"
    echo "Status: $([ $test_passed = true ] && echo "✓ PASS" || echo "✗ FAIL")"
    echo "========================================="

    if [ $test_passed = true ] && [ $completion_time -lt 30000 ]; then
        print_status "PASS" "Completion time requirement met: ${completion_time}ms < 30000ms"
        return 0
    else
        print_status "FAIL" "Completion time requirement not met: ${completion_time}ms >= 30000ms"
        return 1
    fi
}

# Main Test Execution
print_status "INFO" "Starting integration test for Scraper + SearXNG setup..."
echo ""

# Phase 1: Health Checks
print_status "INFO" "Phase 1: Verifying service health..."
echo ""

if wait_for_service "Firecrawl" "${FIRECRAWL_URL}/"; then
    TEST_SCRAPER_HEALTH=true
else
    TEST_SCRAPER_HEALTH=false
fi

if wait_for_service "SearXNG" "${SEARXNG_URL}/search?q=test&format=json"; then
    TEST_SEARXNG_HEALTH=true
else
    TEST_SEARXNG_HEALTH=false
fi

echo ""

# Phase 2: Search Test
if [ "$TEST_SCRAPER_HEALTH" = true ]; then
    print_status "INFO" "Phase 2: Testing search functionality..."
    echo ""

    search_result=$(execute_search "$TARGET_WEBSITE")

    if verify_content "$search_result"; then
        TEST_STATUS="PASSED"
    else
        TEST_STATUS="FAILED"
    fi
else
    print_status "FAIL" "Cannot perform search test - Scraper is not healthy"
    TEST_STATUS="FAILED"
fi

echo ""

# Phase 3: Scrape Test
if [ "$TEST_SCRAPER_HEALTH" = true ]; then
    print_status "INFO" "Phase 3: Testing scraping functionality..."
    echo ""

    scrape_result=$(execute_scrape "$TARGET_WEBSITE")

    if verify_content "$scrape_result"; then
        TEST_STATUS="PASSED"
    else
        TEST_STATUS="FAILED"
    fi
else
    print_status "FAIL" "Cannot perform scrape test - Scraper is not healthy"
    TEST_STATUS="FAILED"
fi

# Phase 4: Report Results
report_results

# Phase 5: Performance Verification
echo ""
print_status "INFO" "Phase 4: Performance verification..."
echo ""

measure_search_performance
PERF_SEARCH=$?

echo ""
measure_completion_time
PERF_COMPLETION=$?

echo ""

if [ $PERF_SEARCH -eq 0 ] && [ $PERF_COMPLETION -eq 0 ]; then
    TEST_STATUS="PASSED"
    exit 0
else
    TEST_STATUS="FAILED"
    exit 1
fi
