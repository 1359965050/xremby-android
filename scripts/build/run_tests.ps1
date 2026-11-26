# PowerShell 测试运行脚本

Write-Host "🧪 运行项目测试..." -ForegroundColor Cyan

# 运行所有测试
Write-Host "📋 运行所有测试..." -ForegroundColor Yellow
flutter test

# 检查退出码
if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ 所有测试通过！" -ForegroundColor Green
    
    # 生成覆盖率报告
    Write-Host "📊 生成覆盖率报告..." -ForegroundColor Yellow
    flutter test --coverage
    
    Write-Host "✅ 覆盖率报告生成在 coverage/lcov.info" -ForegroundColor Green
    Write-Host "💡 提示：使用 VS Code 的 Coverage Gutters 插件查看覆盖率" -ForegroundColor Cyan
} else {
    Write-Host "❌ 测试失败！请检查错误信息。" -ForegroundColor Red
    exit 1
}

# 显示覆盖率摘要
if (Test-Path "coverage/lcov.info") {
    Write-Host "`n📈 覆盖率摘要：" -ForegroundColor Cyan
    $lines = Get-Content "coverage/lcov.info"
    $totalLines = ($lines | Select-String "^LF:").Count
    $coveredLines = ($lines | Select-String "^LH:").Count
    
    if ($totalLines -gt 0) {
        $coverage = [math]::Round(($coveredLines / $totalLines) * 100, 2)
        Write-Host "   总行数: $totalLines" -ForegroundColor White
        Write-Host "   覆盖行数: $coveredLines" -ForegroundColor White
        Write-Host "   覆盖率: $coverage%" -ForegroundColor $(if ($coverage -ge 70) { "Green" } elseif ($coverage -ge 50) { "Yellow" } else { "Red" })
    }
}
