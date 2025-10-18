Run from a shell with AWS credentials configured. Example:

```bash
export AWS_REGION=us-east-1
bash /workspace/aws/provision.sh
```

The script will:
- Create a security group open on ports 80 and 22
- Create a new key pair in `~/.ssh/`
- Launch Ubuntu 24.04 LTS t2.micro with user-data that installs Nginx and deploys the Tic-Tac-Toe app
- Wait for health checks and print `APP_ENDPOINT=http://<IP>:80`

To SSH:
```bash
ssh -i ~/.ssh/<printed-key-name>.pem ubuntu@<IP>
```
