pipeline {
    agent any

    options {
        timeout(time: 30, unit: 'MINUTES')               // timeout global
        buildDiscarder(logRotator(numToKeepStr: '15'))   // 15 derniers builds
        disableConcurrentBuilds()                        // pas de builds concurrents
        skipDefaultCheckout(true)                        // checkout fait dans le stage dédié
        timestamps()
    }

    environment {
        REGISTRY   = 'docker.io'
        IMAGE_NAME = 'TON_USER_DOCKERHUB/demo-api'   // <-- remplacer par <votre_user_dockerhub>/demo-api
        // IMAGE_TAG = <numéro de build>-<7 premiers caractères du commit>, calculé au stage Checkout
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm   // réutilise la configuration SCM du job Multibranch
                script {
                    def shortCommit = sh(script: 'git rev-parse --short=7 HEAD', returnStdout: true).trim()
                    env.IMAGE_TAG = "${env.BUILD_NUMBER}-${shortCommit}"
                }
                echo "Branche : ${env.BRANCH_NAME} | Image : ${IMAGE_NAME}:${IMAGE_TAG}"
            }
        }

        stage('Install & Lint') {
            agent {
                docker {
                    image 'node:22-alpine'
                    reuseNode true            // partage l'espace de travail du nœud
                }
            }
            steps {
                sh 'npm ci --cache .npm --no-audit --no-fund'
                sh 'npm run lint'
            }
        }

        stage('Tests') {
            agent {
                docker {
                    image 'node:22-alpine'
                    reuseNode true
                }
            }
            environment {
                JEST_JUNIT_OUTPUT_DIR  = 'reports'
                JEST_JUNIT_OUTPUT_NAME = 'junit.xml'
            }
            steps {
                sh 'npm test -- --reporters=default --reporters=jest-junit'
            }
            post {
                always {
                    // publié même si un test échoue
                    junit allowEmptyResults: true, testResults: 'reports/*.xml'
                }
            }
        }

        stage('Build image') {
            steps {
                sh '''
                    docker build \
                      --label org.opencontainers.image.revision=$(git rev-parse HEAD) \
                      --label org.opencontainers.image.version=$IMAGE_TAG \
                      -t $IMAGE_NAME:$IMAGE_TAG .
                '''
            }
        }

        stage('Scan sécurité') {
            steps {
                // --exit-code 1 : le pipeline échoue si une CVE CRITICAL est trouvée
                sh '''
                    docker run --rm \
                      -v /var/run/docker.sock:/var/run/docker.sock \
                      -v trivy-cache:/root/.cache/ \
                      aquasec/trivy:latest image \
                      --severity CRITICAL --exit-code 1 --ignore-unfixed --no-progress \
                      $IMAGE_NAME:$IMAGE_TAG
                '''
            }
        }

        stage('Push') {
            when { branch 'main' }
            steps {
                withCredentials([usernamePassword(credentialsId: 'dockerhub-creds',
                                                  usernameVariable: 'DOCKER_USER',
                                                  passwordVariable: 'DOCKER_PASS')]) {
                    // Guillemets simples : le secret n'est jamais interpolé par Groovy
                    sh 'echo "$DOCKER_PASS" | docker login -u "$DOCKER_USER" --password-stdin $REGISTRY'
                }
                sh '''
                    docker push $IMAGE_NAME:$IMAGE_TAG
                    docker tag  $IMAGE_NAME:$IMAGE_TAG $IMAGE_NAME:latest
                    docker push $IMAGE_NAME:latest
                '''
            }
        }

        stage('Déploiement recette') {
            when { branch 'main' }
            steps {
                sh '''
                    docker rm -f demo-api-recette || true
                    docker run -d --name demo-api-recette \
                      -p 3001:3000 \
                      -e APP_VERSION=$IMAGE_TAG \
                      --restart unless-stopped \
                      $IMAGE_NAME:$IMAGE_TAG
                '''
            }
        }

        stage('Smoke test') {
            when { branch 'main' }
            steps {
                // On interroge /health depuis l'intérieur du conteneur de recette (5 essais)
                sh '''
                    for i in 1 2 3 4 5; do
                      if docker exec demo-api-recette wget -qO- http://127.0.0.1:3000/health; then
                        echo ""; echo "Smoke test OK (essai $i)"; exit 0
                      fi
                      echo "Service pas encore prêt (essai $i/5), nouvelle tentative dans 3 s..."
                      sleep 3
                    done
                    echo "Smoke test KO"; docker logs demo-api-recette; exit 1
                '''
            }
        }

        stage('Validation production') {
            when { branch 'main' }
            steps {
                input message: "Déployer ${IMAGE_NAME}:${IMAGE_TAG} en production ?", ok: 'Déployer'
                echo "Déploiement production simulé de ${IMAGE_NAME}:${IMAGE_TAG}"
            }
        }
    }

    post {
        always {
            sh "docker logout ${REGISTRY} || true"
            cleanWs()
        }
        success {
            echo "SUCCÈS : build #${BUILD_NUMBER} (${BRANCH_NAME}) terminé, image ${IMAGE_NAME}:${env.IMAGE_TAG}"
        }
        failure {
            echo "ÉCHEC : build #${BUILD_NUMBER} (${BRANCH_NAME}) en erreur, consulter ${BUILD_URL}console"
        }
    }
}
