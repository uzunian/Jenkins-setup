pipeline {
    agent none
    
    triggers {
        // GitHub webhook trigger (configure in GitHub repository settings)
        githubPush()
        // Polling fallback every 5 minutes
        pollSCM('H/5 * * * *')
    }
    
    options {
        // Keep last 10 builds
        buildDiscarder(logRotator(numToKeepStr: '10'))
        // Timeout after 30 minutes
        timeout(time: 30, unit: 'MINUTES')
    }
    
    stages {
        stage('Build') {
            matrix {
                axes {
                    axis {
                        name 'OS'
                        values 'windows', 'macos'
                    }
                }
                agent {
                    label "${OS}"
                }
                environment {
                    OS = "${OS}"
                }
                stages {
                    stage('Checkout') {
                        steps {
                            checkout scm
                        }
                    }
                    
                    stage('Setup Node.js') {
                        steps {
                            script {
                                // Use NodeJS plugin to setup Node.js 20.x
                                def nodeHome = tool name: 'NodeJS-20', type: 'jenkins.plugins.nodejs.tools.NodeJSInstallation'
                                
                                if (env.OS == 'windows') {
                                    env.PATH = "${nodeHome}\\bin;${env.PATH}"
                                    bat "node --version"
                                } else {
                                    env.PATH = "${nodeHome}/bin:${env.PATH}"
                                    sh "node --version"
                                }
                            }
                        }
                    }
                    
                    stage('Install Dependencies') {
                        steps {
                            script {
                                if (env.OS == 'windows') {
                                    bat 'npm ci'
                                } else {
                                    sh 'npm ci'
                                }
                            }
                        }
                    }
                    
                    stage('Build') {
                        steps {
                            script {
                                if (env.OS == 'windows') {
                                    bat 'npm run build'
                                } else {
                                    sh 'npm run build'
                                }
                            }
                        }
                    }
                    
                    stage('Package') {
                        steps {
                            script {
                                if (env.OS == 'windows') {
                                    bat 'npm run package'
                                } else {
                                    sh 'npm run package'
                                }
                            }
                        }
                    }
                    
                    stage('Archive Artifacts') {
                        steps {
                            script {
                                // Archive artifacts from dist/ folder
                                archiveArtifacts artifacts: 'dist/**/*', fingerprint: true, allowEmptyArchive: false
                            }
                        }
                    }
                }
                post {
                    success {
                        script {
                            // Upload to GitHub Releases if this is a tagged build
                            if (env.TAG_NAME) {
                                if (env.OS == 'windows') {
                                    // Upload Windows artifacts
                                    step([
                                        $class: 'GitHubReleasePublisher',
                                        tagName: env.TAG_NAME,
                                        releaseName: "Release ${env.TAG_NAME}",
                                        releaseBody: "Automated release from Jenkins",
                                        assets: [
                                            [fileName: 'dist/**/*.exe'],
                                            [fileName: 'dist/**/*']
                                        ]
                                    ])
                                } else {
                                    // Upload macOS artifacts
                                    step([
                                        $class: 'GitHubReleasePublisher',
                                        tagName: env.TAG_NAME,
                                        releaseName: "Release ${env.TAG_NAME}",
                                        releaseBody: "Automated release from Jenkins",
                                        assets: [
                                            [fileName: 'dist/**/*.dmg'],
                                            [fileName: 'dist/**/*']
                                        ]
                                    ])
                                }
                            }
                        }
                    }
                    always {
                        // Clean up workspace
                        cleanWs()
                    }
                }
            }
        }
    }
    
    post {
        success {
            echo 'Build completed successfully!'
        }
        failure {
            echo 'Build failed. Check logs for details.'
        }
        always {
            echo 'Pipeline execution completed.'
        }
    }
}

