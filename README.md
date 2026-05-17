# netswitch

Switch apt and Docker mirrors between Iran and global repos.

## Install
```bash
sudo cp netswitch.sh /usr/local/bin/netswitch
sudo chmod +x /usr/local/bin/netswitch
```

## Usage
```bash
sudo netswitch ir      # Iran mirrors (fastest selected automatically)
sudo netswitch global  # Global repos
sudo netswitch status  # Show current config
```
