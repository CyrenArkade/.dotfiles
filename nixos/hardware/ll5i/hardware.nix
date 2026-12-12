{  inputs, pkgs, ... }:

{
  imports = [
    inputs.watt.nixosModules.watt
    ./hardware-configuration.nix
  ];

  # Use Watt module from flake input instead of from NixOS
  disabledModules = [
    "services/hardware/watt.nix"
  ];

  # Not automatically detected
  fileSystems = {
    "/".options = [ "compress=zstd" ];
    "/home".options = [ "compress=zstd" ];
    "/nix".options = [ "compress=zstd" "noatime" ];
  };

  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;

  # Power management
  services.watt.enable = true;
  services.logind.settings.Login = {
    HandleLidSwitch = "suspend-then-hibernate";
    HandleLidSwitchExternalPower = "suspend-then-hibernate";
  };

  # Swap
  swapDevices = [{
    device = "/var/lib/swapfile";
    size = 16 * 1024; # 16 GB
  }];
  zramSwap.enable = true;

  # Graphics
  services.xserver.videoDrivers = [
    "nvidia"
  ];
  hardware.graphics = {
    enable = true;
    extraPackages = [ pkgs.intel-media-driver ];
  };
  hardware.nvidia = {
    open = true;
    modesetting.enable = true;
    dynamicBoost.enable = true;
    powerManagement = {
      enable = true;
      finegrained = true;
    };
    prime = {
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
      offload = {
        enable = true;
        enableOffloadCmd = true;
      };
    };
  };

  # Remap copilot to ctrl
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings = {
        main = {
          "f23+leftshift+leftmeta" = "layer(control)"; # copilot to ctrl
          capslock = "escape";
        };
      };
    };
  };

  # Setup symlink so hyprland knows what GPU to use
  services.udev.extraRules = ''
    KERNEL=="card*", KERNELS=="0000:00:02.0", SUBSYSTEM=="drm", SUBSYSTEMS=="pci", SYMLINK+="dri/hyprland-gpu"
  '';
}
