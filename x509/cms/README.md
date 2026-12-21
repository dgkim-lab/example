# CMS 메시지와 파일 암호화

- [공개 인증서 내보내기, 지문 확인 및 가져오기](SHARING.md)
- [GPG와 CMS 비교 및 다중 수신자 암호화](GPG.md)

이 디렉터리에서 실행한다. `Alice`는 원하는 CN(영문, 숫자, 점, 밑줄, 하이픈)으로 바꾼다.
인증서는 한 번만 생성한다. 같은 이름으로 다시 생성하면 기존 키를 보호하기 위해 중단한다.
아래 예제의 출력 파일은 덮어쓰므로 새 파일명을 사용한다.

## OpenSSL 3

```sh
./create.sh Alice
echo '안녕하세요!' | ./encrypt.sh Alice > message.cms
./decrypt.sh Alice < message.cms

./encrypt.sh Alice < input.zip > file.cms
./decrypt.sh Alice < file.cms > restored.zip
cmp input.zip restored.zip
```

표준 입력과 출력을 사용하므로 텍스트와 바이너리 파일을 같은 방식으로 처리한다.
현재 작업 폴더의 `keys/Alice/cert.pem`은 공개 인증서이고 `key.pem`은 암호 없는 실습용 개인 키다.
공개 인증서만 공유한다. Git은 keys 폴더와 PEM, CER, CMS 파일을 무시한다.

## Windows PowerShell 5.1

```powershell
.\create.ps1 -CN Alice
.\encrypt.ps1 -CN Alice -Message '안녕하세요!' | Set-Content message.cms -Encoding ascii
.\decrypt.ps1 -Path message.cms

.\encrypt.ps1 -CN Alice -Path input.txt | Set-Content file.cms -Encoding ascii
.\decrypt.ps1 -Path file.cms -OutFile restored.txt
(Get-FileHash input.txt).Hash -eq (Get-FileHash restored.txt).Hash
```

복호화할 때는 Windows가 암호문에 맞는 개인 키를 찾는다.
`-Encoding ascii`는 CMS 암호문을 저장할 때만 적용한다.
파일은 원본 바이트를 Base64 문자열로 변환한 뒤 암호화한다.
복호화 시 `-OutFile`을 지정하면 원래 인코딩과 줄바꿈까지 복원한다.
ZIP이나 이미지도 가능하다. 파일 전체와 변환된 문자열을 메모리에 올리므로 작은 파일 실습에 적합하다.

인증서는 `Cert:\CurrentUser\My`에 남는다. `certmgr.msc`에서 개인 → 인증서로 확인하거나 다음 명령을 쓴다.

```powershell
Get-ChildItem Cert:\CurrentUser\My -DocumentEncryptionCert
```

## OpenSSL 3에서 Windows 수신자에게 보내기

Windows에서 공개 인증서만 내보내고 Alice.cer를 OpenSSL 쪽에 복사한다.

```powershell
$cert = Get-ChildItem Cert:\CurrentUser\My -DocumentEncryptionCert | Where-Object Subject -eq 'CN=Alice'
Export-Certificate -Cert $cert -FilePath Alice.cer
```

PowerShell 파일 예제와 호환되도록 OpenSSL에서도 파일을 먼저 Base64로 변환한다.

```sh
openssl base64 -in input.txt | openssl cms -encrypt -binary -aes256 -outform PEM Alice.cer > file.cms
```

Windows에서 위의 `decrypt.ps1 -Path file.cms -OutFile restored.txt`로 복원한다.
