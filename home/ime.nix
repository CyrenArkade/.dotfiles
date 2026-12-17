{ pkgs, ... }:

{
  i18n.inputMethod = {
    enable = false;
    type = "fcitx5";
    fcitx5 = {
      systemd.enable = true;
      waylandFrontend = true;
      
      addons = with pkgs; [
        qt6Packages.fcitx5-chinese-addons
      ];

      # wtf is this syntax?? why use ini for this?????
      settings.inputMethod = {
        GroupOrder."0" = "Default";
        "Groups/0" = {
          Name = "Default";
          "Default Layout" = "us";
          DefaultIM = "pinyin";
        };
        "Groups/0/Items/0".Name = "keyboard-us";
        "Groups/0/Items/1".Name = "pinyin";
      };
    };
  };

  catppuccin.fcitx5.enable = true;
}
