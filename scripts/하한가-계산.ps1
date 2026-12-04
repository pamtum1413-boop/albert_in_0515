# 공헌이익율 0%가 되는 최저 판매가(하한가)를 채널 수수료별로 계산한다.
#
#   공헌이익 = 판매가 × (1 - 수수료율) - 원가
#   공헌이익 = 0  →  하한가 = 원가 / (1 - 수수료율)
#
# 이 하한가가 "손해 보지 않는 가장 싼 값" = 가격 경쟁력의 한계선이다.
# 실제 제안가는 이 값 이상으로만 내려갈 수 있다.
#
# 11번가 T쇼페는 할인 분담이 추가로 붙는다:
#   공헌이익 = 판매가 × (1 - 수수료율) - 원가 - 셀러분담액
#   셀러분담액 = min(판매가 × 할인율, 한도) × 0.6
#   2만원 이상: 할인 50%, 한도 5,000원 → 셀러 최대 3,000원
#   2만원 미만: 할인 30%, 한도 3,000원 → 셀러 최대 1,800원

param(
  [string]$Master = "$PSScriptRoot\상품마스터.csv",
  [double]$Shipping = 0,
  [string]$Out = ""
)

$items = Import-Csv $Master -Encoding UTF8

function Floor([double]$cost, [double]$fee) {
  return [math]::Ceiling(($cost + $Shipping) / (1 - $fee) / 10) * 10   # 10원 단위 올림
}

# T쇼페 하한가: 분담액이 판매가에 의존하므로 수렴 계산
function FloorTshope([double]$cost, [double]$fee) {
  $p = ($cost + $Shipping) / (1 - $fee)
  for ($i = 0; $i -lt 60; $i++) {
    if ($p -ge 20000) { $share = [math]::Min($p * 0.50, 5000) * 0.6 }
    else              { $share = [math]::Min($p * 0.30, 3000) * 0.6 }
    $next = ($cost + $Shipping + $share) / (1 - $fee)
    if ([math]::Abs($next - $p) -lt 1) { $p = $next; break }
    $p = $next
  }
  return [math]::Ceiling($p / 10) * 10
}

$rows = foreach ($i in $items) {
  $cost = [double]$i.최종원가
  $cur  = [double]$i.기준판매가
  $f12  = Floor $cost 0.12
  [pscustomobject]@{
    상품명        = $i.상품명
    '중량(g)'     = $i.'중량(g)'
    수량          = $i.수량
    원가          = [int]$cost
    현재판매가    = [int]$cur
    '하한가@10%'  = Floor $cost 0.10
    '하한가@12%'  = $f12
    '하한가@15%'  = Floor $cost 0.15
    '하한가_T쇼페'= FloorTshope $cost 0.12
    '현재가여유'  = [int]($cur - $f12)      # 음수면 현재 판매가가 이미 적자
  }
}

if ($Out) { $rows | Export-Csv -Path $Out -NoTypeInformation -Encoding UTF8; "rows: $($rows.Count) -> $Out" }
else { $rows | Sort-Object 현재가여유 -Descending | Format-Table -AutoSize }
