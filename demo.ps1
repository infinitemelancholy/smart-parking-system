# 智能停车场管理系统 —— 一键演示脚本
#
# 用法：  .\demo.ps1            （完整演示）
#         .\demo.ps1 -SkipTests （跳过 mvn test，直接演示）
#
# 脚本会在 ./demo_data 下使用独立的数据目录，不影响默认的 ./data。

[CmdletBinding()]
param(
    [switch]$SkipTests
)

$ErrorActionPreference = 'Stop'
Set-Location -Path $PSScriptRoot

$DemoData = Join-Path $PSScriptRoot 'demo_data'

function Write-Section {
    param([string]$Title)
    Write-Host ''
    Write-Host ('=' * 72) -ForegroundColor Cyan
    Write-Host "  $Title" -ForegroundColor Cyan
    Write-Host ('=' * 72) -ForegroundColor Cyan
}

function Invoke-Demo {
    param(
        [string]$Label,
        [string[]]$Keys
    )
    Write-Host ''
    Write-Host "--- $Label ---" -ForegroundColor Yellow
    $Keys -join "`n" | java -cp "$PSScriptRoot\target\classes" parking.Main $DemoData
}

# ---------------------------------------------------------------- 0. 准备
Write-Section '0. 清理并编译'
if (Test-Path $DemoData) { Remove-Item -Recurse -Force $DemoData }
Write-Host "已清理演示数据目录: $DemoData"

mvn -B -q clean package -DskipTests
if ($LASTEXITCODE -ne 0) { throw 'Maven 编译失败' }
Write-Host '编译成功。' -ForegroundColor Green

# ---------------------------------------------------------------- 1. 测试
if (-not $SkipTests) {
    Write-Section '1. 运行单元测试与集成测试'
    mvn -B test
    if ($LASTEXITCODE -ne 0) { throw '测试失败' }
}

# ---------------------------------------------------------------- 2. 查空位
Write-Section '2. 首次启动：初始化默认车位并查询空车位'
Invoke-Demo -Label '菜单 1 —— 查询空车位（应为 14 个）' -Keys @('1', '7')

# ---------------------------------------------------------------- 3. 入场
Write-Section '3. 车辆入场：三种车型分别入场'
Write-Host '小汽车 HK1234 应分到 C01（普通车位）'
Write-Host '卡车   HK8888 应分到 L01（大型车位）'
Write-Host '电动车 HK7777 应分到 C02（第一个可用且能停的车位）'
Invoke-Demo -Label '菜单 2 —— 三种车型入场' -Keys @('2', '1', 'HK1234', '2', '3', 'HK8888', '2', '4', 'HK7777', '7')

# ---------------------------------------------------------------- 4. 在场
Write-Section '4. 查询当前在场车辆'
Invoke-Demo -Label '菜单 4 —— 应列出 3 台车' -Keys @('4', '7')

# ---------------------------------------------------------------- 5. 异常
Write-Section '5. 异常演示：重复入场 + 非法输入'
Invoke-Demo -Label '菜单 2 —— 重复车牌 HK1234（应提示 already parked）' -Keys @('abc', '99', '2', '1', '', '2', '1', 'HK1234', '7')

# ---------------------------------------------------------------- 6. 出场
Write-Section '6. 车辆出场并计费'
Write-Host 'HK1234 入场 20:13，出场 23:13，共 3 小时 × 5.0 = 15.00 HKD'
Invoke-Demo -Label '菜单 3 —— 出场并于 y 支付' -Keys @('3', 'HK1234', '1', '2026-12-02 23:13', 'y', '7')

# ---------------------------------------------------------------- 7. 记录与收入
Write-Section '7. 查询停车记录与总收入'
Invoke-Demo -Label '菜单 5 + 6 —— 记录应为 1 条，收入 15.00 HKD' -Keys @('5', '6', '7')

# ---------------------------------------------------------------- 8. 释放校验
Write-Section '8. 确认车位已释放'
Invoke-Demo -Label '菜单 1 —— 应为 12 个空位，且 C01 在列表中' -Keys @('1', '7')

# ---------------------------------------------------------------- 9. 重启恢复
Write-Section '9. 重启验证持久化（关键验收项）'
Write-Host '重启后：剩余 2 台车仍在场，12 个空位，收入 15.00 HKD'
Invoke-Demo -Label '重启后 —— 菜单 4 + 1 + 6' -Keys @('4', '1', '6', '7')

# ---------------------------------------------------------------- 10. 数据文件
Write-Section '10. 数据文件内容'
foreach ($f in @('spots.txt', 'active_tickets.txt', 'records.txt')) {
    $p = Join-Path $DemoData $f
    Write-Host ''
    Write-Host "--- data/$f ---" -ForegroundColor Yellow
    if (Test-Path $p) {
        Get-Content $p | ForEach-Object { Write-Host $_ }
    } else {
        Write-Host '(文件不存在)'
    }
}

Write-Section '演示完成'
Write-Host '全部演示步骤执行完毕。' -ForegroundColor Green
