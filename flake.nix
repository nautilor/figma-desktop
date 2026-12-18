{
  description = "Unofficial Figma desktop app for Linux (Rust + wry/WebKitGTK)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      rust-overlay,
    }:
    flake-utils.lib.eachSystem [ "x86_64-linux" "aarch64-linux" ] (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [ (import rust-overlay) ];
        };

        rustToolchain = pkgs.rust-bin.stable.latest.default.override {
          extensions = [
            "rust-src"
            "rust-analyzer"
            "clippy"
            "rustfmt"
          ];
        };

        nativeBuildInputs = with pkgs; [
          pkg-config
          wrapGAppsHook3
        ];

        buildInputs = with pkgs; [
          webkitgtk_4_1
          gtk3
          glib
          libsoup_3
          cairo
          pango
          gdk-pixbuf
          atk
          openssl
          glib-networking
          gsettings-desktop-schemas
          gst_all_1.gstreamer
          gst_all_1.gst-plugins-base
          gst_all_1.gst-plugins-good
          gst_all_1.gst-plugins-bad
          gst_all_1.gst-libav
        ];
        # Baked into the binary at build time (see setup_runtime_env in main.rs)
        # so it also runs outside the dev shell.
        schemaDirs = "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}:${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}";
        gioModuleDir = "${pkgs.glib-networking}/lib/gio/modules";
        gstPluginPath = pkgs.lib.makeSearchPath "lib/gstreamer-1.0" (
          with pkgs.gst_all_1;
          [
            gstreamer
            gst-plugins-base
            gst-plugins-good
            gst-plugins-bad
            gst-libav
          ]
        );
      in
      {
        packages.default = pkgs.rustPlatform.buildRustPackage {
          pname = "figma-desktop";
          version = "0.1.0";
          src = self;
          cargoLock.lockFile = ./Cargo.lock;
          nativeBuildInputs = nativeBuildInputs ++ [ pkgs.imagemagick ];
          inherit buildInputs;

          FIGMA_SCHEMA_DIRS = schemaDirs;
          GIO_MODULE_DIR = gioModuleDir;
          GST_PLUGIN_SYSTEM_PATH_1_0 = gstPluginPath;

          postInstall = ''
            install -Dm644 ${./packaging/figma.desktop} \
              $out/share/applications/figma-desktop.desktop
            # Ship the icon so it exists even if the system theme lacks it.
            for size in 48 128 256 512; do
              mkdir -p $out/share/icons/hicolor/''${size}x''${size}/apps
              magick ${./packaging/figma-desktop.png} -resize ''${size}x''${size} \
                $out/share/icons/hicolor/''${size}x''${size}/apps/figma-desktop.png
            done
            install -Dm644 ${./packaging/figma-desktop.png} \
              $out/share/pixmaps/figma-desktop.png
          '';

          meta = {
            description = "Unofficial Figma desktop app";
            mainProgram = "figma-desktop";
            platforms = pkgs.lib.platforms.linux;
          };
        };

        apps.default = flake-utils.lib.mkApp { drv = self.packages.${system}.default; };

        devShells.default = pkgs.mkShell {
          nativeBuildInputs = nativeBuildInputs ++ [ rustToolchain ];
          inherit buildInputs;

          shellHook = ''
            export GIO_MODULE_DIR="${gioModuleDir}"
            export FIGMA_SCHEMA_DIRS="${schemaDirs}"
            export XDG_DATA_DIRS="${schemaDirs}:$XDG_DATA_DIRS"
            export GST_PLUGIN_SYSTEM_PATH_1_0="${gstPluginPath}"
            export LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath buildInputs}:$LD_LIBRARY_PATH"
            # WebKitGTK DMABUF renderer breaks on some NVIDIA/Wayland setups
            export WEBKIT_DISABLE_DMABUF_RENDERER=1
          '';
        };

        formatter = pkgs.nixpkgs-fmt;
      }
    );
}
