{ lib, pkgs, currentSystemName, ... }:

let
  daq = currentSystemName == "laptop";
  bindS3Uart = pkgs.writeShellScript "bind-s3-uart" ''
    set -eu
    ${pkgs.kmod}/bin/modprobe cp210x
    printf '%s\n' '11ca 0205' > /sys/bus/usb-serial/drivers/cp210x/new_id
  '';
in {
  environment.systemPackages = with pkgs; [
    stlink
    openocd
    esptool
    libusb1
    # Prefer this interpreter over the plain Python in machines/shared.nix.
    (lib.hiPrio (python3.withPackages (ps: with ps;
      [ pyusb ] ++ lib.optionals daq [ numpy scipy pyarrow pyserial ])))
  ];

  # Grant the active local session access to ST-LINK/V2 without sudo.
  # Avoid the upstream ST-LINK rule's world-writable device permissions.
  # The tag must be set before systemd's 73-seat-late.rules applies the ACL.
  services.udev.packages = [
    (pkgs.writeTextDir "lib/udev/rules.d/70-embedded-stlink.rules" ''
      SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="0483", ATTR{idProduct}=="3748", TAG+="uaccess"
    '')
    (pkgs.writeTextDir "lib/udev/rules.d/70-embedded-s3-uart.rules" ''
      ACTION=="add", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="11ca", ATTR{idProduct}=="0205", RUN+="${bindS3Uart}"
      SUBSYSTEM=="tty", KERNEL=="ttyUSB*", ATTRS{idVendor}=="11ca", ATTRS{idProduct}=="0205", TAG+="uaccess"
    '')
    # Keep this DAQ awake on both embedded hosts, including hosts without TLP.
    # Run after TLP's 85-tlp.rules on USB enumeration.
    (pkgs.writeTextDir "lib/udev/rules.d/90-embedded-daq-power.rules" ''
      ACTION=="add", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="1ced", ATTR{idProduct}=="1002", TEST=="power/control", ATTR{power/control}="on"
    '')
    # Grant the active local session access on both embedded hosts.
    (pkgs.writeTextDir "lib/udev/rules.d/70-embedded-daq.rules" ''
      SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="1ced", ATTR{idProduct}=="1002", TAG+="uaccess"
    '')
  ];
}
