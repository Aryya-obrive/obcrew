param(
    [string]$ServiceType = "MECHANIC",
    [string]$Phone = "6666622222",
    [string]$PickupAddress = "Linking Road, Bandra West, Mumbai",
    [double]$Lat = 19.0596,
    [double]$Lng = 72.8295,
    [string]$DropoffAddress = "Chhatrapati Shivaji Maharaj Int'l Airport T2, Mumbai",
    [double]$DropoffLat = 19.0896,
    [double]$DropoffLng = 72.8656
)

$baseUrl = "https://ob-park-backend.onrender.com"

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "       OBCREW LIVE TEST JOB DISPATCH ENGINE" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

# Step 1: Connect as Partner
Write-Host "`n[1/4] Authenticating Partner (+91 $Phone)..." -ForegroundColor Yellow
$loginRes = Invoke-RestMethod -Uri "$baseUrl/auth/login" -Method Post -ContentType "application/json" -Body "{`"firebaseIdToken`":`"mock-token-$Phone`",`"targetRole`":`"$ServiceType`"}"
$crewToken = $loginRes.accessToken

$crewHeaders = @{
    "Authorization" = "Bearer $crewToken"
    "Accept" = "application/json"
    "Content-Type" = "application/json"
}

# Step 2: Clear any unfinished active bookings and set partner Online
Write-Host "[2/4] Checking Partner Availability & Setting Online..." -ForegroundColor Yellow
try {
    # Set partner online so job can be accepted
    Invoke-RestMethod -Uri "$baseUrl/crew/duty-status" -Method Patch -Headers $crewHeaders -Body '{"isOnline":true}' | Out-Null
    
    $myBookings = Invoke-RestMethod -Uri "$baseUrl/bookings/my" -Headers $crewHeaders
    $activeList = $myBookings.data | Where-Object { $_.status -in @("ACCEPTED", "ARRIVED", "IN_PROGRESS") }
    foreach ($active in $activeList) {
        Write-Host "  -> Clearing previous booking $($active.bookingCode) ($($active.status))..." -ForegroundColor DarkYellow
        try {
            $cancelBody = @{ reason = "Automated test cleanup" } | ConvertTo-Json
            Invoke-RestMethod -Uri "$baseUrl/bookings/$($active.id)/cancel" -Method Post -Headers $crewHeaders -Body $cancelBody | Out-Null
        } catch {
            try {
                Invoke-RestMethod -Uri "$baseUrl/bookings/$($active.id)/complete" -Method Post -Headers $crewHeaders -Body "{}" | Out-Null
            } catch {}
        }
    }
} catch {
    Write-Host "  Notice: Could not query existing bookings: $_" -ForegroundColor DarkGray
}

# Step 3: Customer creates booking
Write-Host "[3/4] Creating Customer Booking ($ServiceType)..." -ForegroundColor Yellow
$custRes = Invoke-RestMethod -Uri "$baseUrl/auth/mock-login" -Method Post -ContentType "application/json" -Body '{"targetRole":"CUSTOMER"}'
$custToken = $custRes.accessToken

$custHeaders = @{
    "Authorization" = "Bearer $custToken"
    "Accept" = "application/json"
    "Content-Type" = "application/json"
}

$bodyMap = @{
    serviceType = $ServiceType
    pickupAddress = $PickupAddress
    pickupLat = $Lat
    pickupLng = $Lng
}
if ($ServiceType -eq "DRIVER" -and $DropoffAddress -ne "") {
    $bodyMap["dropoffAddress"] = $DropoffAddress
    $bodyMap["dropoffLat"] = $DropoffLat
    $bodyMap["dropoffLng"] = $DropoffLng
}
$body = $bodyMap | ConvertTo-Json

$bookingRes = Invoke-RestMethod -Uri "$baseUrl/bookings/create" -Method Post -Headers $custHeaders -Body $body
$booking = $bookingRes.data
$bookingId = $booking.id
$bookingCode = $booking.bookingCode
$otp = $booking.startOtp

# Step 4: Partner accepts booking
Write-Host "[4/4] Assigning Job to Partner (+91 $Phone)..." -ForegroundColor Yellow
$acceptRes = Invoke-RestMethod -Uri "$baseUrl/bookings/$bookingId/accept" -Method Post -Headers $crewHeaders -Body "{}"

Write-Host "`n==========================================================" -ForegroundColor Green
Write-Host "  JOB DISPATCHED SUCCESSFULLY TO YOUR DEVICE!" -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Green
Write-Host "  Booking Code:   $bookingCode" -ForegroundColor White
Write-Host "  Status:         ACCEPTED (Active)" -ForegroundColor Cyan
Write-Host "  Pickup:         $PickupAddress ($Lat, $Lng)" -ForegroundColor White
if ($ServiceType -eq "DRIVER" -and $DropoffAddress -ne "") {
    Write-Host "  Drop-off:       $DropoffAddress ($DropoffLat, $DropoffLng)" -ForegroundColor White
}
Write-Host "  Estimated Fare: ₹ $($booking.estimatedFare)" -ForegroundColor White
Write-Host "  CUSTOMER OTP:   $otp" -ForegroundColor Magenta
Write-Host "==========================================================" -ForegroundColor Green
Write-Host "`nNEXT STEPS IN YOUR APP:" -ForegroundColor Yellow
Write-Host "1. Pull down to refresh (or hot reload with 'r' in Flutter terminal)."
Write-Host "2. You will see $bookingCode banner on Home and in the Jobs tab."
Write-Host "3. Tap 'MARK ARRIVED' -> 'ENTER OTP' ($otp) -> 'COMPLETE TRIP'."
Write-Host "==========================================================`n"
