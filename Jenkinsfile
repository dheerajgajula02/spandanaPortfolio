// spandana-rs.com: built, tested and released by the home Jenkins (https://jenkins.dheerajgajula.com, job websites/spandana).
//
//   push to main     -> fresh builder container -> content check -> image -> candidate test -> our registry
//                       -> staging copy https://spandana-main-int.dhcp.win -> AI tests (job websites/spandana/ai-tests)
//                       -> live on CT 240 only if the AI tests allow it (only the "spandana-portfolio" container is swapped,
//                       ~2 s, automatic rollback) -> public check -> email (with the AI test result)
//   push to a branch -> same build and test -> preview at https://spandana-<branch>-int.dhcp.win (NetBird only)
//                       -> AI tests on the preview -> email with the link. The live site is not touched; the preview is
//                       removed after the merge.
// AI tests = the plain-English files in ai-tests/ (edit them here or on the Command Center). What a red / yellow result
// does (stop, warn, nothing) is the switch for this site on the Command Center; Normal if it can't be reached.
// The image is this repo's Dockerfile (nginx, /version.json = the commit). The old Jenkinsfile built and deployed on the
// old Jenkins server itself (boulderserver, until 2026-12); its scripts in advancednetman/ are still used for the checks.
//
// Shared steps (ciRun, ciBuilder, ciImage, ciPush, deploySite, siteCheck, rollbackSite, previewSite, prunePreviews, aiTest):
// github.com/dheerajgajula02/jenkins-library. Secrets: the vault (ci@vault.home), never this repo.
@Library('homelab') _

def SITE = 'spandana'                         // site name in the deploy APIs (CT 240 live, CT 248 previews)
def REPO = 'spandana-portfolio'               // image name in our registry
def SITE_NAME = 'spandana-rs.com'
def PUBLIC_URL = 'https://spandana-rs.com'

properties([
    disableConcurrentBuilds(),
    buildDiscarder(logRotator(numToKeepStr: '30')),
])

ciRun(site: SITE, siteName: SITE_NAME, publicUrl: PUBLIC_URL, base: 'main', timeoutMinutes: 60) {
    // 1) build, test, push: on GitHub Actions (.github/workflows/home-build.yml) or on a throwaway builder here, as the
    //    Command Center says (tab Builds; Jenkins builds it here if GitHub can't). The steps below are the home builder's.
    ciBuild(site: SITE, repo: REPO, github: 'dheerajgajula02/spandanaPortfolio',
            cpu: 2, memoryMB: 2048) {           // static nginx site: no build step inside the image
        stage('Checkout') {
            ciCheckout()                        // sets env.REVISION (+ commit details for the email)
        }
        stage('Check content') {
            sh 'sh ci/validate.sh'              // section links, local assets, one h1, résumé is a PDF; shell syntax
        }
        stage('Build image') {
            ciImage(repo: REPO, tag: env.REVISION)
        }
        stage('Test candidate') {
            sh 'sh ci/candidate.sh "$IMAGE" "$REVISION"'
        }
        stage('Push image') {
            ciPush(repo: REPO, tag: env.REVISION)
        }
    }
    // 2) release, from Jenkins itself (deploy tokens never reach the builder)
    if (env.BRANCH_NAME == 'main') {
        stage('Staging copy') {
            previewSite(site: SITE, branch: 'main', tag: env.REVISION, staging: true)
        }
        stage('AI tests') {
            aiTest(site: SITE, url: env.STAGING_URL, kind: 'staging')   // stops here (nothing goes live) if the switch says so
        }
        stage('Deploy live') {
            deploySite(site: SITE, tag: env.REVISION)
        }
        stage('Verify public site') {
            try {
                siteCheck(url: PUBLIC_URL, revision: env.REVISION, revisionJson: '/version.json', text: 'Spandana R S',
                          paths: ['/styles.css', '/script.js', '/assets/spandana-resume.pdf', '/healthz'], attempts: 30)
            } catch (e) {
                rollbackSite(site: SITE)
                env.CI_ROLLED_BACK = 'yes'
                throw e
            }
        }
        stage('Remove merged previews') {
            removePreview(site: SITE, branch: 'main')                   // the staging copy is not needed any more
            prunePreviews(site: SITE, siteName: SITE_NAME, repo: 'dheerajgajula02/spandanaPortfolio', base: 'main')
        }
    } else {
        stage('Preview') {
            previewSite(site: SITE, branch: env.BRANCH_NAME, tag: env.REVISION)
        }
        stage('AI tests') {
            aiTest(site: SITE, url: env.PREVIEW_URL, kind: 'preview')
        }
    }
}
