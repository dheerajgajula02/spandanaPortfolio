pipeline {
    // Docker and Tailscale are local to this controller host.
    agent { label 'built-in' }
    options {
        disableConcurrentBuilds()
        skipDefaultCheckout(true)
        timestamps()
        timeout(time: 15, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '20'))
    }
    triggers {
        githubPush()
        pollSCM('H/5 * * * *')
    }
    environment {
        IMAGE_REPOSITORY = 'spandana-portfolio'
        CONTAINER_NAME = 'spandana-portfolio'
        BIND_ADDRESS = '100.96.78.56'
        HOST_PORT = '3002'
        PUBLIC_URL = 'https://spandana-rs.com'
    }
    stages {
        stage('Checkout main') {
            steps {
                deleteDir()
                checkout scm
                script {
                    env.GIT_COMMIT = sh(script: 'git rev-parse HEAD', returnStdout: true).trim()
                }
                sh 'git --no-pager log -1 --format="%h %s"'
            }
        }
        stage('Validate content and configuration') {
            steps {
                sh 'python3 advancednetman/automation/validate.py'
                sh 'sh -n advancednetman/automation/candidate.sh advancednetman/automation/deploy.sh'
            }
        }
        stage('Build immutable Docker image') {
            steps {
                sh '''
                    docker build --build-arg "REVISION=$GIT_COMMIT" --label "org.opencontainers.image.revision=$GIT_COMMIT" \
                        -t "$IMAGE_REPOSITORY:$GIT_COMMIT" .
                '''
            }
        }
        stage('Test isolated candidate') {
            steps {
                sh 'sh advancednetman/automation/candidate.sh "$IMAGE_REPOSITORY:$GIT_COMMIT"'
            }
        }
        stage('Deploy and verify') {
            steps {
                sh 'sh advancednetman/automation/deploy.sh "$IMAGE_REPOSITORY:$GIT_COMMIT"'
            }
        }
    }
    post {
        always {
            archiveArtifacts artifacts: 'deployment.json', allowEmptyArchive: true, fingerprint: true
        }
        success { echo 'Spandana portfolio is healthy at https://spandana-rs.com' }
        failure { echo 'Deployment failed. See the failing stage; the deploy script restores the previous container if promotion fails.' }
    }
}
