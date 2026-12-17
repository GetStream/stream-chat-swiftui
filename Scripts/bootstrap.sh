#!/usr/bin/env bash
# shellcheck source=/dev/null
# Usage: ./bootstrap.sh
# This script will:
#   - install SwiftLint, SwiftFormat, SwiftGen
#   - link git hooks
#   - install allure dependencies if `INSTALL_ALLURE` environment variable is provided
#   - install sonar-scanner if `INSTALL_SONAR` environment variable is provided
# If you get `zsh: permission denied: ./bootstrap.sh` error, please run `chmod +x bootstrap.sh` first

function puts {
  echo
  echo -e "👉 ${1}"
}

# Set bash to Strict Mode (http://redsymbol.net/articles/unofficial-bash-strict-mode/)
set -Eeuo pipefail

trap "echo ; echo ❌ The Bootstrap script failed to finish without error. See the log above to debug. ; echo" ERR

source ./Githubfile

if [ "${GITHUB_ACTIONS:-}" != "true" ]; then
  puts "Set up git hooks"
  bundle install
  bundle exec lefthook install
fi

OS="$(uname -s)"

# Linux runners only lint the code. SwiftGen has no Linux build.
if [[ $OS == Linux && ${SKIP_SWIFT_BOOTSTRAP:-} != true ]]; then
  puts "Install SwiftLint v${SWIFT_LINT_VERSION}"
  DOWNLOAD_URL="https://github.com/realm/SwiftLint/releases/download/${SWIFT_LINT_VERSION}/swiftlint_linux_amd64.zip"
  DOWNLOAD_PATH="/tmp/swiftlint-${SWIFT_LINT_VERSION}.zip"
  wget "$DOWNLOAD_URL" -O "$DOWNLOAD_PATH"
  shasum -a 256 -c - <<< "$SWIFT_LINT_LINUX_SHA256  $DOWNLOAD_PATH"
  unzip -o "$DOWNLOAD_PATH" -d "/tmp/swiftlint-${SWIFT_LINT_VERSION}"
  # The dynamic binary needs libxml2.so.2, which Ubuntu 26.04 lacks.
  sudo install -m 755 "/tmp/swiftlint-${SWIFT_LINT_VERSION}/swiftlint-static" /usr/local/bin/swiftlint
  swiftlint version

  puts "Install SwiftFormat v${SWIFT_FORMAT_VERSION}"
  DOWNLOAD_URL="https://github.com/nicklockwood/SwiftFormat/releases/download/${SWIFT_FORMAT_VERSION}/swiftformat_linux.zip"
  DOWNLOAD_PATH="/tmp/swiftformat-${SWIFT_FORMAT_VERSION}.zip"
  wget "$DOWNLOAD_URL" -O "$DOWNLOAD_PATH"
  shasum -a 256 -c - <<< "$SWIFT_FORMAT_LINUX_SHA256  $DOWNLOAD_PATH"
  unzip -o "$DOWNLOAD_PATH" -d "/tmp/swiftformat-${SWIFT_FORMAT_VERSION}"
  sudo install -m 755 "/tmp/swiftformat-${SWIFT_FORMAT_VERSION}/swiftformat_linux" /usr/local/bin/swiftformat
  swiftformat --version
fi

if [[ $OS != Linux && ${SKIP_SWIFT_BOOTSTRAP:-} != true ]]; then
  puts "Install SwiftLint v${SWIFT_LINT_VERSION}"
  DOWNLOAD_URL="https://github.com/realm/SwiftLint/releases/download/${SWIFT_LINT_VERSION}/SwiftLint.pkg"
  DOWNLOAD_PATH="/tmp/SwiftLint-${SWIFT_LINT_VERSION}.pkg"
  wget "$DOWNLOAD_URL" -O "$DOWNLOAD_PATH"
  shasum -a 256 -c - <<< "$SWIFT_LINT_SHA256  $DOWNLOAD_PATH"
  sudo installer -pkg "$DOWNLOAD_PATH" -target /
  swiftlint version

  puts "Install SwiftFormat v${SWIFT_FORMAT_VERSION}"
  DOWNLOAD_URL="https://github.com/nicklockwood/SwiftFormat/releases/download/${SWIFT_FORMAT_VERSION}/swiftformat.zip"
  DOWNLOAD_PATH="/tmp/swiftformat-${SWIFT_FORMAT_VERSION}.zip"
  BIN_PATH="/usr/local/bin/swiftformat"
  brew uninstall swiftformat || true
  wget "$DOWNLOAD_URL" -O "$DOWNLOAD_PATH"
  shasum -a 256 -c - <<< "$SWIFT_FORMAT_SHA256  $DOWNLOAD_PATH"
  unzip -o "$DOWNLOAD_PATH" -d /tmp/swiftformat-${SWIFT_FORMAT_VERSION}
  sudo mv /tmp/swiftformat-${SWIFT_FORMAT_VERSION}/swiftformat "$BIN_PATH"
  sudo chmod +x "$BIN_PATH"
  swiftformat --version

  puts "Install SwiftGen v${SWIFT_GEN_VERSION}"
  DOWNLOAD_URL="https://github.com/SwiftGen/SwiftGen/releases/download/${SWIFT_GEN_VERSION}/swiftgen-${SWIFT_GEN_VERSION}.zip"
  DOWNLOAD_PATH="/tmp/swiftgen-${SWIFT_GEN_VERSION}.zip"
  INSTALL_DIR="/usr/local/lib/swiftgen"
  BIN_PATH="/usr/local/bin/swiftgen"
  wget "$DOWNLOAD_URL" -O "$DOWNLOAD_PATH"
  shasum -a 256 -c - <<< "$SWIFT_GEN_SHA256  $DOWNLOAD_PATH"
  sudo rm -rf "$INSTALL_DIR"
  sudo install -d -m 755 /usr/local/lib "$INSTALL_DIR"
  sudo unzip -o "$DOWNLOAD_PATH" -d "$INSTALL_DIR"
  sudo chmod -R a+rX "$INSTALL_DIR"
  sudo sudo rm -f "$BIN_PATH"
  sudo sudo ln -s "$INSTALL_DIR/bin/swiftgen" "$BIN_PATH"
  swiftgen --version
fi

if [[ ${INSTALL_SONAR-default} == true ]]; then
  puts "Install sonar scanner v${SONAR_VERSION}"
  SONAR_PLATFORM="macosx-x64"
  SONAR_CHECKSUM="$SONAR_SHA256"
  if [[ $OS == Linux ]]; then SONAR_PLATFORM="linux-x64"; SONAR_CHECKSUM="$SONAR_LINUX_SHA256"; fi
  DOWNLOAD_URL="https://binaries.sonarsource.com/Distribution/sonar-scanner-cli/sonar-scanner-cli-${SONAR_VERSION}-${SONAR_PLATFORM}.zip"
  wget "${DOWNLOAD_URL}" -O ./fastlane/sonar.zip
  shasum -a 256 -c - <<< "$SONAR_CHECKSUM  ./fastlane/sonar.zip"
  cd fastlane
  unzip sonar.zip
  rm sonar.zip
  cd ..
  mv "fastlane/sonar-scanner-${SONAR_VERSION}-${SONAR_PLATFORM}" fastlane/sonar
  chmod +x ./fastlane/sonar/bin/sonar-scanner
fi

if [[ ${INSTALL_ALLURE-default} == true ]]; then
  puts "Install allurectl v${ALLURECTL_VERSION}"
  DOWNLOAD_URL="https://github.com/allure-framework/allurectl/releases/download/${ALLURECTL_VERSION}/allurectl_darwin_amd64"
  wget "${DOWNLOAD_URL}" -O ./fastlane/allurectl
  shasum -a 256 -c - <<< "$ALLURECTL_SHA256  ./fastlane/allurectl"
  chmod +x ./fastlane/allurectl

  puts "Install xcresults v${XCRESULTS_VERSION}"
  DOWNLOAD_URL="https://github.com/eroshenkoam/xcresults/releases/download/${XCRESULTS_VERSION}/xcresults"
  wget "${DOWNLOAD_URL}" -O ./fastlane/xcresults
  shasum -a 256 -c - <<< "$XCRESULTS_SHA256  ./fastlane/xcresults"
  chmod +x ./fastlane/xcresults
fi

if [[ ${INSTALL_YEETD-default} == true ]]; then
  PACKAGE="yeetd-normal.pkg"
  puts "Install yeetd v${YEETD_VERSION}"
  wget "https://github.com/biscuitehh/yeetd/releases/download/${YEETD_VERSION}/${PACKAGE}" -O "${PACKAGE}"
  shasum -a 256 -c - <<< "$YEETD_SHA256  ${PACKAGE}"
  sudo installer -pkg ${PACKAGE} -target /
  puts "Running yeetd daemon"
  yeetd &
fi

if [[ ${INSTALL_IPSW-default} == true ]]; then
  puts "Install ipsw v${IPSW_VERSION}"
  FILE="ipsw_${IPSW_VERSION}_macOS_universal.tar.gz"
  wget "https://github.com/blacktop/ipsw/releases/download/v${IPSW_VERSION}/${FILE}" -O "${FILE}"
  shasum -a 256 -c - <<< "$IPSW_SHA256  ${FILE}"
  tar -xzf "$FILE"
  chmod +x ipsw
  sudo mv ipsw /usr/local/bin/
fi

if [[ ${INSTALL_INTERFACE_ANALYZER-default} == true ]]; then
  puts "Install interface-analyser v${INTERFACE_ANALYZER_VERSION}"
  FILE="interface-analyser"
  ASSET="$FILE"
  CHECKSUM="$INTERFACE_ANALYZER_SHA256"
  if [[ $OS == Linux ]]; then
    ASSET="${FILE}-linux"
    CHECKSUM="$INTERFACE_ANALYZER_LINUX_SHA256"
  fi
  wget "https://github.com/GetStream/stream-module-interface-analyser/releases/download/v${INTERFACE_ANALYZER_VERSION}/${ASSET}" -O "${FILE}"
  shasum -a 256 -c - <<< "$CHECKSUM  ${FILE}"
  chmod +x ${FILE}
  sudo mv ${FILE} /usr/local/bin/
fi
