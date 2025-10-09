//deploy
pipeline {
    agent any
    triggers {
        pollSCM('H/2 * * * *') // Polls the SCM every 2 minutes for changes
    }
    stages {
        stage("Install and configure the puppet agent on the slave node") {
            agent { label 'stageServer'}
            steps {
                sh '''
                    sudo apt update -y
                    sudo apt install puppet-agent -y
                    sudo systemctl enable puppet
                    sudo systemctl start puppet
                '''
            }
        }
        stage("Push an Ansible configuration on the test server to install docker") {
            agent { label 'master' }
            steps {
                sh '''
                sudo /root/.local/bin/ansible-playbook -i inventory.ini install_docker.yml
                '''
            }
        }
        stage("Pull the PHP website, and the Dockerfile from the git repo and build and deploy your PHP docker container") {
            agent { label 'stageServer' }
            steps {
                script {
                    // Define variables for clarity
                    def gitRepoUrl = 'https://github.com/onesaif/devops.git' // e.g., https://github.com/applebite/projCert.git
                    def branchName = 'main'
                    def imageName = "applebite-php-app:latest"
                    def containerName = "applebite-test-container"
                    def appDir = "projCert-repo" // Local directory to clone into

                    // --- 1. Pull Code (Git Checkout) ---
                    echo "1. Pulling PHP website code and Dockerfile from Git..."
                    git branch: branchName, url: gitRepoUrl
                    // After this step, all files (including the Dockerfile and the PHP app) 
                    // are available in the workspace of the 'test-server-slave'.

                    // --- 2. Build Docker Container Image ---
                    echo "2. Building Docker image: ${imageName}..."
                    
                    // NOTE: The Dockerfile is in the root of the cloned directory, 
                    // and the 'php-app' folder inside the clone contains the actual PHP code.
                    sh "docker rmi \$(docker images ${imageName} -q) || true"
                    sh "docker image prune -f"
                    sh "docker build --platform linux/amd64 -t ${imageName} ."
                    
                    // --- 3. Deploy Container on Test Server ---
                    echo "3. Deploying container on Test Server..."

                    // Stop and remove any existing container instance with the same name (cleanup)
                    // The '|| true' ensures the pipeline doesn't fail if the container doesn't exist.
                    sh "docker stop ${containerName} || true"
                    sh "docker rm ${containerName} || true"

                    // Run the new container, mapping internal port 80 to external port 8080 
                    // (or any other free port for testing)
                    sh "docker run -d --platform linux/amd64 -p 8080:80 --name ${containerName} ${imageName}"

                    echo "Deployment successful. Application should be accessible on port 8080 of the Test Server."
                }
            }
        }
        stage("If Job 3 fails, delete the running container on the Test Server") {
            agent { label 'stageServer' }
            when { 
                // Only run this stage if the previous stage (Job 3) failed
                expression { return currentBuild.result == 'FAILURE' } 
            }
            steps {
                echo "Job 3 failed. Deleting container as part of cleanup (Job 4)..."
                // This command forces the deletion of the container
                sh "docker rm -f applebite-test-container || true" 
            }
        }
    }
}
