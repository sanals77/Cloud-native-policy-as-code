# Cloud-Native Policy-as-Code Dashboard Startup Script
# Starts the Flask dashboard and optionally Prometheus/Grafana

param(
    [switch]$WithMonitoring,
    [switch]$OpenBrowser
)

$ErrorActionPreference = "Continue"

function Write-ColorOutput {
    param([string]$Message, [string]$Color = "White")
    Write-Host $Message -ForegroundColor $Color
}

Write-Host ""
Write-ColorOutput "========================================================" "Cyan"
Write-ColorOutput "   Cloud-Native Policy-as-Code Dashboard                " "Cyan"
Write-ColorOutput "   DevOps Security Compliance Monitoring                " "Cyan"
Write-ColorOutput "========================================================" "Cyan"
Write-Host ""

# Get script directory
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectRoot = Split-Path -Parent $scriptDir

# Check if Python is available
if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
    Write-ColorOutput "ERROR: Python is not installed or not in PATH" "Red"
    exit 1
}

# Install requirements
Write-ColorOutput "Installing Python dependencies..." "Yellow"
pip install -r "$scriptDir\requirements.txt" -q

if ($WithMonitoring) {
    Write-ColorOutput "`nStarting monitoring services..." "Yellow"
    
    # Check if Docker is available
    if (Get-Command docker -ErrorAction SilentlyContinue) {
        # Start Prometheus
        Write-ColorOutput "  Starting Prometheus..." "White"
        docker stop prometheus 2>$null
        docker rm prometheus 2>$null
        docker run -d --name prometheus -p 9090:9090 `
            -v "$projectRoot\observability\prometheus\prometheus.yml:/etc/prometheus/prometheus.yml" `
            prom/prometheus 2>$null
        
        # Start Grafana
        Write-ColorOutput "  Starting Grafana..." "White"
        docker stop grafana 2>$null
        docker rm grafana 2>$null
        docker run -d --name grafana -p 3000:3000 `
            -e "GF_SECURITY_ADMIN_PASSWORD=admin" `
            grafana/grafana 2>$null
        
        # Start metrics exporter
        Write-ColorOutput "  Starting Metrics Exporter..." "White"
        Start-Process python -ArgumentList "$projectRoot\observability\policy-metrics-exporter.py" -WindowStyle Hidden
        
        Write-ColorOutput "  Monitoring services started!" "Green"
    } else {
        Write-ColorOutput "  Docker not available - skipping monitoring services" "Yellow"
    }
}

Write-Host ""
Write-ColorOutput "Starting Flask Dashboard..." "Yellow"
Write-Host ""
Write-ColorOutput "Dashboard URL:     http://localhost:5000" "Green"
Write-ColorOutput "Prometheus URL:    http://localhost:9090" "White"
Write-ColorOutput "Grafana URL:       http://localhost:3000 (admin/admin)" "White"
Write-ColorOutput "GitHub Actions:    https://github.com/sanals77/Cloud-native-policy-as-code/actions" "White"
Write-Host ""
Write-ColorOutput "Press Ctrl+C to stop the dashboard" "Yellow"
Write-Host ""

if ($OpenBrowser) {
    Start-Sleep -Seconds 2
    Start-Process "http://localhost:5000"
}

# Start the Flask app
Set-Location $scriptDir
python app.py
