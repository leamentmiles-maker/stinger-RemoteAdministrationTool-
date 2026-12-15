# stinger-RemoteAdministrationTool-
# stinger-RemoteAdministrationTool-


To start the service the commands are below make sure your files are in that specific directory to start make sure you change your IP address and port when you open it and make sure your settings are configured to your IP and a port of your choosing <img width="1920" height="1080" alt="Screenshot_2026-12-15_01_10_52" src="https://github.com/user-attachments/assets/9061a485-cff5-49d5-a4d6-08fd5d084207" />
<img width="1920" height="1080" alt="Screenshot_2026-12-15_01_10_33" src="https://github.com/user-attachments/assets/8e8e7777-0cac-4b60-be39-27842f170fbf" />

to install 
git clone https://github.com/leamentmiles-maker/stinger-RemoteAdministrationTool-.git


cd ~/Desktop/stinger

sudo -v
sudo apt install -y lsof psmisc
sudo fuser -k -n tcp 5000
pkill -f "node server.js"
sleep 2
ss -ltnp | grep :4000 || echo "PORT FREE"


./start.sh
