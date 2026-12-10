# Jenkins + Docker Swarm CI/CD Pipeline (PayTM-style demo)

Two Jenkins pipelines automate the full container lifecycle: **build images -> push to DockerHub -> deploy to a Docker Swarm cluster**.

## Project Flow
```
 Developer
    | git push
    v
 GitHub repo
    |
    v
 Jenkins job 1: Jenkinsfile.build-push
    | docker build (1 Dockerfile -> 4 images: movies, train, dth, recharge)
    | docker push
    v
 DockerHub  (hpakala53/paytmmovies, paytmtrain, paytmdth, paytmrecharge)
    |
    v
 Jenkins job 2: Jenkinsfile.deploy
    | docker stack deploy -c docker-compose.yml paytm
    v
 Docker Swarm cluster (1 manager + 2 workers)
    |-- movies   :81  (3 replicas)
    |-- train    :82  (3 replicas)
    |-- dth      :83  (3 replicas)
    '-- recharge :84  (3 replicas)
```

## Key Concepts
| Tool | Purpose |
|---|---|
| Dockerfile | Builds an image automatically |
| Docker Compose file | Describes multiple services |
| Docker Swarm | Runs containers across multiple servers |
| Docker Stack | Swarm + Compose: deploys the compose file to the swarm |
| Jenkins | Automates build, push and deploy |

## Project Structure
```
Dockerfile              Ubuntu + Apache, page title set by a build argument
index.html              Web page template (__SERVICE_TITLE__ is replaced at build time)
docker-compose.yml      4 services, 3 replicas each, rolling updates
Jenkinsfile.build-push  Job 1: build and push the images
Jenkinsfile.deploy      Job 2: deploy the stack to Swarm
docs/setup.md           Server, Jenkins and Swarm setup
```

## How to Run (short version)
1. Set up the servers, Docker, Swarm and Jenkins: see [docs/setup.md](docs/setup.md).
2. Add the DockerHub credentials in Jenkins (ID `dockerhub-creds`).
3. Create job `docker-build-push` with script path `Jenkinsfile.build-push`, and run it.
4. Create job `docker-deploy` with script path `Jenkinsfile.deploy`, and run it.
5. Open `http://<ANY_SWARM_NODE_IP>:81` (also 82, 83, 84).

## Useful Commands
```bash
docker stack services paytm          # services and replicas
docker stack ps paytm                # where each replica runs
docker service logs paytm_movies     # logs
docker stack rm paytm                # remove the stack
```

## Problems I Solved
| Problem | Cause | Fix |
|---|---|---|
| Jenkins would not start | New Jenkins needs Java 21 | Installed Java 21 Corretto |
| Node offline in Jenkins | Low free temp space | Freed `/tmp`, adjusted threshold |
| `Couldn't find any revision` | Branch was `main`, default was `master` | Set `branch: 'main'` |
| `permission denied ... docker.sock` | `jenkins` user not in the docker group | `usermod -aG docker jenkins`, restart Jenkins |
| `open Dockerfile: no such file` | Wrong file name (`Dockerfile.txt`) | Renamed to `Dockerfile` |
| `Additional property replica is not allowed` | Typo in compose file | Changed to `replicas` |

## Security Notes
- DockerHub login is stored in Jenkins Credentials, never in code. Use a DockerHub access token.
- Use `usermod -aG docker jenkins`, not `chmod 777 /var/run/docker.sock`.
- Restrict ports 8080 (Jenkins) and 22 (SSH) to your IP. Swarm ports are only for the cluster's own security group.
- The register form is a demo and does not store anything.

## Future Improvements
- Tag images with the build number instead of only `latest`.
- Add a GitHub webhook so every push triggers the pipeline.
- Chain the deploy job after the build job automatically.
- Add a health check and image vulnerability scan (Trivy).

## Author
Yash
