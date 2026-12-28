pipeline {
    agent {
        label 'linux'
    }
    options {
        timestamps();
        timeout(time: 15, unit: 'MINUTES')
    }
    stages {
        stage('Backup Policy Check') {
            steps {
                sh '''
                    set -eu
                    test -f jenkins/06-platform-governance/46-platform-config/backup-policy.md
                    echo '备份策略文件存在：请确认配置、Job、插件清单和密钥恢复方案均已覆盖。'
                '''
            }
        }
        stage('Restore Drill Gate') {
            steps {
                echo '生产环境应在隔离 Jenkins 实例执行恢复演练，并记录 RTO、RPO 和失败项。'
            }
        }
    }
}
