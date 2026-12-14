{ config, pkgs, inputs, ... }:

let
  inirFeaturePackages = with pkgs; [
    cliphist
    ffmpeg
    grim
    hyprpicker
    imagemagick
    inir-accel
    jq
    libnotify
    pulseaudio
    slurp
    tesseract
    wf-recorder
    wl-clipboard
    xdg-user-dirs
  ];
in
{
  imports =
    [
      ./hardware-configuration.nix
      # ...
    ];

  # --------------------------------------------------------------------------------------------------------
  # -----------------------------------------       BOOTING      -------------------------------------------
  # ----------------------------------------- AND BASIC SETTINGS -------------------------------------------
  # --------------------------------------------------------------------------------------------------------

  boot = {
    kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-bore-lto-x86_64-v3;
    loader = {
      limine = {
        enable = true;
        efiInstallAsRemovable = true;
        resolution = "1920x1080";
        maxGenerations = 10;
        style = {
          wallpapers = [ pkgs.nixos-artwork.wallpapers.simple-dark-gray.kdeFilePath ];
          interface = {
            branding = "NixOS";
          };
        };
      };
      efi.canTouchEfiVariables = true;
    };
    extraModulePackages = with config.boot.kernelPackages; [
      v4l2loopback
    ];
    kernelModules = [ "v4l2loopback" "ntsync" "uinput" ];
    extraModprobeConfig = ''
      options v4l2loopback devices=1 video_nr=1 card_label="OBS Cam" exclusive_caps=1
    '';
    tmp.cleanOnBoot = true;
  };

  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = {
      LC_ADDRESS = "ru_RU.UTF-8";
      LC_IDENTIFICATION = "ru_RU.UTF-8";
      LC_MEASUREMENT = "ru_RU.UTF-8";
      LC_MONETARY = "ru_RU.UTF-8";
      LC_NAME = "ru_RU.UTF-8";
      LC_NUMERIC = "ru_RU.UTF-8";
      LC_PAPER = "ru_RU.UTF-8";
      LC_TELEPHONE = "ru_RU.UTF-8";
      LC_TIME = "ru_RU.UTF-8";
    };
  };

  users.users = {
    quriosity = {
      isNormalUser = true;
      description = "Quriosity";
      extraGroups = [ "networkmanager" "wheel" "kvm" "input" ];
      shell = pkgs.zsh;
    };
  };

  security.polkit.enable = true;
  networking.hostName = "asuspc";
  time.timeZone = "Europe/Moscow";
  system.nixos.label = "NixOS";
  qt.platformTheme = "qt5ct";

  # --------------------------------------------------------------------------------------------------------
  # ---------------------------------------- HARDWARE DRIVERS ----------------------------------------------
  # --------------------------------------------------------------------------------------------------------

  hardware = {
    graphics = {
      enable = true;
    };
    nvidia = {
      modesetting.enable = true;
      powerManagement.enable = false;
      powerManagement.finegrained = false;
      open = true;
      nvidiaSettings = false;
      package = config.boot.kernelPackages.nvidiaPackages.latest;
    };
    nvidia-container-toolkit.enable = true;
  };

  # --------------------------------------------------------------------------------------------------------
  # -------------------------------------------- PACKAGES --------------------------------------------------
  # --------------------------------------------------------------------------------------------------------

  # Package installation
  environment.systemPackages = with pkgs; [
    wget
    curl
    git
    fastfetch
    btop
    gnupg
    gdu
    podman-compose
    podman-tui

    zenity
    nur.repos.quriosity.tabby
  ] ++ inirFeaturePackages;

  # Package settings
  programs = {
    steam = {
      enable = true;
      remotePlay.openFirewall = true;
      dedicatedServer.openFirewall = true;
      protontricks.enable = true;
      package = pkgs.steamWithMillennium.override {
        extraPkgs = pkgs: with pkgs; [
          freetype fontconfig libXcursor libXi libXinerama libXScrnSaver libpng libpulseaudio
        ];
      };
      extraCompatPackages = with pkgs; [
        nur.repos.quriosity.proton-cachyos-v3
        proton-ge-bin
      ];
    };
    inir = {
      enable = true;
      desktop.enable = true;
      families = [ "iris" "waffle" "ii" "nihil" ];
      extraPackages = with pkgs; [
        libsecret
        swayidle
        geoclue2
        wlsunset
        cava
        yt-dlp
        socat
        deno
        networkmanagerapplet
        kdePackages.syntax-highlighting
        kdePackages.plasma-integration
        kdePackages.kconfig
        kdePackages.layer-shell-qt
      ] ++ inirFeaturePackages;
    };
    appimage = {
      enable = true;
      binfmt = true;
    };
    nix-ld = {
      enable = true;
    };
    zsh = {
      enable = true;
      enableCompletion = true;
      autosuggestions.enable = true;
      syntaxHighlighting.enable = true;
      ohMyZsh = {
        enable = true;
        plugins = [
          "web-search"
          "z"
          "sudo"
          "gpg-agent"
        ];
        theme = "ys";
      };
      shellAliases = {
        la = "ls -la";
        cls = "clear";
        flpull = "nix flake update";
        flchk = "nix flake check";
        update = "sudo nixos-rebuild boot --flake ~/nixconf#asuspc";
        clean-gens = "sudo nix-collect-garbage -d && nix-collect-garbage -d";
      };
      histSize = 10000;
      histFile = "$HOME/.zsh_history";
      setOptions = [
        "HIST_IGNORE_ALL_DUPS"
      ];
    };
    neovim = {
      enable = true;
      viAlias = true;
      vimAlias = true;
    };
    throne = {
      enable = true;
      tunMode.enable = true;
    };
    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
    };
    mtr.enable = true;
    virt-manager.enable = true;
  };

  quriosity = {
    sddm-themes = {
      echo = {
        enable = true;
        package = pkgs.nur.repos.quriosity.echo-sddm;
        type = "pure";
        loginMode = "select";
      };
    };
  };

  # Virtualisation (podman/docker and virtual machines)
  virtualisation = {
    containers = {
      enable = true;
    };
    podman = {
      enable = true;
      defaultNetwork.settings.dns_enabled = true;
    };
    libvirtd = {
      enable = true;
      qemu.vhostUserPackages = with pkgs; [ virtiofsd ];
    };
  };

  # fonts
  fonts = {
    packages = with pkgs; [
      freetype
      fontconfig
      dejavu_fonts
      (google-fonts.override {
        fonts = [ "MontserratAlternates" ];
      })
    ];
  };

  # --------------------------------------------------------------------------------------------------------
  # -------------------------------------------- SERVICES --------------------------------------------------
  # --------------------------------------------  ENVVARS --------------------------------------------------
  # --------------------------------------------------------------------------------------------------------

  services = {
    xserver ={
      xkb = {
        layout = "us";
        variant = "";
      };
      videoDrivers = ["nvidia"];
    };
    displayManager = {
      sddm = {
        enable = true;
        wayland.enable = true;
        theme = "echo";
        extraPackages = (with pkgs.qt6; [
            qtsvg
            qtdeclarative
            qt5compat
          ]);
      };
    };
    power-profiles-daemon.enable = true;
    flatpak.enable = true;
    gvfs.enable = true;
  };

  nix = {
    settings = {
      substituters = [ 
        "https://cache.nixos.org"
        "https://quriosity.cachix.org"
        "https://cache.lantian.pub/lantian"
      ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "quriosity.cachix.org-1:wrsxWt1/K2VDRwjw8SEa25seSp8wryXAtPhea5gqR/w="
        "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
      ];
      experimental-features = [ "nix-command" "flakes" ];
      nix-path = [
        "nixpkgs=/nix/var/nix/profiles/per-user/root/channels/nixos"
        "nixos-config=/home/quriosity/nixconf/configuration.nix"
        "/nix/var/nix/profiles/per-user/root/channels"
      ];
    };
  };

  systemd.user.services.inir.serviceConfig.Environment = [
    "QT_QPA_PLATFORMTHEME=qt5ct"
    "QT_STYLE_OVERRIDE=Darkly"
  ];

  environment = {
    stub-ld.enable = false;
    sessionVariables = {
      INIR_ACCEL = "${pkgs.inir-accel}/bin/inir-accel";
    };
    etc = {
      "nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json".text = ''
  {
    "rules": [
      {
        "pattern": { "feature": "procname", "matches": "niri" },
        "profile": "Limit Free Buffer Pool On Wayland Compositors"
      }
    ],
    "profiles": [
      {
        "name": "Limit Free Buffer Pool On Wayland Compositors",
        "settings": [
          { "key": "GLVidHeapReuseRatio", "value": 0 }
        ]
      }
    ]
  }
'';
    };
  };
  # --------------------------------------------------------------------------------------------------------
  # ------------------------------------------ NETWORKING --------------------------------------------------
  # --------------------------------------------------------------------------------------------------------

  # services.openssh.enable = true;

  networking = {
    networkmanager.enable = true;
    firewall.trustedInterfaces = [ "virbr0" ];
    hosts = {
      # GTA Online fix
      "0.0.0.0" = [
        "paradise-s1.battleye.com"
        "test-s1.battleye.com"
        "paradiseenhanced-s1.battleye.com"
      ];
    };
  };

  # --------------------------------------------------------------------------------------------------------
  # ------------------------------------------ DO NOT TOUCH ------------------------------------------------
  # --------------------------------------------------------------------------------------------------------

  nixpkgs.config.allowUnfree = true;
  system.stateVersion = "25.11";
}