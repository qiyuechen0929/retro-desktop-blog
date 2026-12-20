param(
  [switch]$Push,
  [string]$CommitMsg = "chore: deploy blog update"
)
$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $RepoRoot

Write-Host "[1/4] Building Hexo blog..." -ForegroundColor Cyan
npx hexo generate
if ($LASTEXITCODE -ne 0) { throw "Hexo build failed" }

Write-Host "[2/4] Uploading to Guangzhou ECS & pre-compressing..." -ForegroundColor Cyan
$TmpTar = Join-Path $env:TEMP "blog-public-deploy.tar.gz"
python -c "
import tarfile
with tarfile.open(r'$TmpTar', 'w:gz') as tf:
    tf.add('public', arcname='.')
"
scp -P 443 $TmpTar root@120.24.49.174:/tmp/blog-public-deploy.tar.gz
ssh -p 443 root@120.24.49.174 'tar -xzf /tmp/blog-public-deploy.tar.gz -C /www/wwwroot/060929.xyz/public/ && rm -f /tmp/blog-public-deploy.tar.gz && find /www/wwwroot/060929.xyz/public -type f \( -name "*.html" -o -name "*.css" -o -name "*.js" -o -name "*.json" -o -name "*.xml" \) -exec gzip -9 -k -f {} + && echo ECS_BLOG_OK'
Remove-Item -Force $TmpTar -ErrorAction SilentlyContinue

Write-Host "[3/4] Flushing AWS Singapore edge cache & verifying https://060929.xyz/ ..." -ForegroundColor Cyan
ssh -p 443 -i "$env:USERPROFILE\.ssh\ekko_aws" ubuntu@47.129.181.70 "sudo rm -rf /var/cache/nginx/blog/* && echo AWS_SG_CACHE_CLEARED"
curl.exe -sI -H "Accept-Encoding: br, gzip" https://060929.xyz/ | Select-String -Pattern "HTTP/|cf-cache-status:|content-encoding:|permissions-policy:|content-security-policy:"

if ($Push) {
  Write-Host "[4/4] Pushing to GitHub..." -ForegroundColor Cyan
  git add -A
  git commit -m $CommitMsg
  git push origin HEAD
} else {
  Write-Host "[4/4] Done! (Pass -Push to also commit & push to GitHub)" -ForegroundColor Green
}
