#!/bin/sh

set -eu

ARCH=$(uname -m)

echo "Installing package dependencies..."
echo "---------------------------------------------------------------"
pacman -Syu --noconfirm \
	cargo             \
	libxcursor        \
	libxi             \
	libxkbcommon      \
	libxkbcommon-x11

echo "Installing debloated packages..."
echo "---------------------------------------------------------------"
get-debloated-pkgs --add-opengl --prefer-nano

# Comment this out if you need an AUR package
make-aur-package zenity-rs-bin

# If the application needs to be manually built that has to be done down here
echo "Building deckcraft..."
echo "---------------------------------------------------------------"
git clone https://github.com/storytold/deckcraft.git ./deckcraft && (
	cd ./deckcraft

	TAG=$(git tag --sort=-v:refname | grep -vi 'rc\|alpha\|beta\|nightly' | head -1)
	git checkout "$TAG"
	echo "${TAG#v}" > ~/version

	# The AppImage is updated by its own package manager: drop the in-app release check, its
	# "update available" prompt and the self-update that would replace this build.
	git apply ../patches/0001-disable-update-checker.patch

	export CARGO_PROFILE_RELEASE_LTO=thin
	export CARGO_PROFILE_RELEASE_PANIC=abort
	cargo build --locked --release -p deckcraft -p deckcraft-cli

	cp -v ./target/release/deckcraft ./target/release/deckcraft-cli /usr/bin
	chmod +x /usr/bin/deckcraft /usr/bin/deckcraft-cli
	cp -v ./packaging/linux/ai.storyteller.deckcraft.desktop /usr/share/applications
	mkdir -p /usr/share/icons
	cp -rv ./assets/app-icon/hicolor /usr/share/icons
)
