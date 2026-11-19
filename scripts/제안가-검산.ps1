# 제안가를 넣으면 공헌이익과 공헌이익율을 검산한다.
# 고객사에 보내는 숫자는 반드시 이걸로 확인한 뒤 쓴다.
#
# 사용법:
#   .\제안가-검산.ps1 -Fee 0.12 -Plan "순대국 전통 10묶음=29900","한우 곱창=15900"
#   .\제안가-검산.ps1 -Fee 0.15 -Plan "한우 사골=7500" -SellerShare 1800

param(
  [string]$Master = "$PSScriptRoot\상품마스터.csv",
  [Parameter(Mandatory=$true)][string[]]$Plan,   # "상품명=제안가"
  [double]$Fee = 0.12,
  [double]$Shipping = 0,
  [double]$SellerShare = 0    # 11번가 T쇼페 등 할인 분담액
)

$items = Import-Csv $Master -Encoding UTF8

$out = foreach ($p in $Plan) {
  $kv = $p -split '='
  $name = $kv[0].Trim()
  $price = [double]$kv[1]

  $it = $items | Where-Object { $_.상품명.Trim() -eq $name }
  if (-not $it) { Write-Warning "상품마스터에 없음: $name"; continue }
  if ($it -is [array]) { $it = $it[0] }

  $cost = [double]$it.최종원가
  $margin = $price * (1 - $Fee) - $cost - $Shipping - $SellerShare

  [pscustomobject]@{
    상품명      = $name
    '중량(g)'   = $it.'중량(g)'
    수량        = $it.수량
    현재판매가  = [int]$it.기준판매가
    제안가      = [int]$price
    '할인율(%)' = [math]::Round((1 - $price / [double]$it.기준판매가) * 100, 1)
    원가        = [int]$cost
    "수수료$([int]($Fee*100))%" = [int][math]::Round($price * $Fee)
    분담액      = [int]$SellerShare
    공헌이익    = [int][math]::Round($margin)
    '이익율(%)' = [math]::Round(($margin / $price) * 100, 1)
    판정        = if ($margin -gt 0) { "OK" } else { "적자" }
  }
}

$out | Format-Table -AutoSize
$bad = $out | Where-Object { $_.판정 -eq "적자" }
if ($bad) { Write-Warning "적자 $($bad.Count)건 — 제안서에 넣지 말 것" } else { "전 건 공헌이익 0원 초과" }
