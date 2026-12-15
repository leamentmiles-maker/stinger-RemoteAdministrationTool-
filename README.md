# stinger-RemoteAdministrationTool-
# stinger-RemoteAdministrationTool-


To start the service the commands are below make sure your files are in that specific directory to start <img width="1920" height="1080" alt="Screenshot_2026-12-15_01_10_52" src="https://github.com/user-attachments/assets/9061a485-cff5-49d5-a4d6-08fd5d084207" />
<img width="1920" height="1080" alt="Screenshot_2026-12-15_01_10_33" src="https://github.com/user-attachments/assets/8e8e7777-0cac-4b60-be39-27842f170fbf" />


cd ~/Desktop/stinger

sudo -v
sudo apt install -y lsof psmisc
sudo fuser -k -n tcp 5000
pkill -f "node server.js"
sleep 2
ss -ltnp | grep :5000 || echo "PORT FREE"


./start.sh
