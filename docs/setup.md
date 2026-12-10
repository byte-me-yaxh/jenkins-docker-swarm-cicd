# Setup Guide (Amazon Linux 2023 on EC2)

Plan: **3 servers** in the same VPC: 1 Swarm manager (also runs Jenkins) and 2 workers.

## 1. Security group ports
| Port | Use | Source |
|---|---|---|
| 22 | SSH | Your IP |
| 8080 | Jenkins | Your IP |
| 81-84 | The apps | Anywhere (or your IP) |
| 2377 TCP, 7946 TCP/UDP, 4789 UDP | Swarm | The same security group |

## 2. Install Docker (all 3 servers)
```bash
sudo dnf install docker -y
sudo systemctl enable --now docker
sudo usermod -aG docker ec2-user      # log out and in again
```

## 3. Create the Swarm
On the **manager**:
```bash
docker swarm init --advertise-addr <MANAGER_PRIVATE_IP>
```
Copy the `docker swarm join --token ...` command it prints and run it on both **workers**. Then on the manager:
```bash
docker node ls          # 3 nodes should be Ready
```

## 4. Install Jenkins (on the manager)
Jenkins needs **Java 21**:
```bash
sudo dnf install -y java-21-amazon-corretto git
java -version
```
Add the Jenkins repository and install it by following the current commands at https://www.jenkins.io/doc/book/installing/linux/ (Red Hat section), then:
```bash
sudo systemctl enable --now jenkins
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
```
Open `http://<MANAGER_PUBLIC_IP>:8080`, enter the password, and install the suggested plugins.

## 5. Let Jenkins use Docker
```bash
sudo usermod -aG docker jenkins
sudo systemctl restart jenkins
sudo -u jenkins docker ps        # must work without errors
```
Do not use `chmod 777 /var/run/docker.sock`. It is insecure and resets when Docker restarts.

## 6. DockerHub credentials in Jenkins
1. DockerHub > Account Settings > Security > **New Access Token**.
2. Jenkins > Manage Jenkins > Credentials > Global > **Add Credentials**.
3. Kind: *Username with password*. Username: your DockerHub username. Password: the access token. **ID: `dockerhub-creds`**.

## 7. Create the two Jenkins jobs
For each: **New Item > Pipeline > Pipeline > Definition: Pipeline script from SCM > SCM: Git**.
- Repository URL: your GitHub repo URL
- Branch: `*/main`
- Jenkins job 1 name `docker-build-push`, Script Path `Jenkinsfile.build-push`
- Jenkins job 2 name `docker-deploy`, Script Path `Jenkinsfile.deploy`

Edit `DOCKERHUB_USER` in `Jenkinsfile.build-push` and the image names in `docker-compose.yml` if your DockerHub username is different.

## 8. Run and verify
1. Run `docker-build-push`. Check the 4 repositories on DockerHub.
2. Run `docker-deploy`, then:
```bash
docker stack services paytm       # REPLICAS should be 3/3
```
3. Open `http://<ANY_NODE_PUBLIC_IP>:81`, `:82`, `:83`, `:84`. Swarm answers on every node.

## 9. Scale or update
```bash
docker service scale paytm_movies=5
```
To update: change the code, push, and run job 1 and job 2 again.

## 10. Cleanup
```bash
docker stack rm paytm
docker swarm leave --force       # on every node
```
Terminate the EC2 instances to stop charges.
