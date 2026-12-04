"""Cross-repository contracts; run in a checkout containing the sibling repositories."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


WORKSPACE = Path(os.environ.get('ELINEA_WORKSPACE', Path(__file__).resolve().parents[2]))
DEPLOY = Path(__file__).resolve().parents[1]
RENAMES = {
    'elinea-admin': 'elinea-ecommerce-admin',
    'elinea-storefront': 'elinea-ecommerce-storefront',
}


class EcosystemContracts(unittest.TestCase):
    def test_workspace_is_not_a_package_monorepo(self):
        self.assertFalse((WORKSPACE / 'package.json').exists())
        self.assertFalse((WORKSPACE / 'pnpm-workspace.yaml').exists())

    def test_reorganized_repositories_retain_original_history(self):
        baseline = json.loads((DEPLOY / 'docs/ecosystem/baseline/repositories.json').read_text())
        for record in baseline:
            repository = WORKSPACE / RENAMES.get(record['repository'], record['repository'])
            if not repository.exists():
                self.skipTest('Full sibling workspace is required')
            with self.subTest(repository=repository.name):
                self.assertTrue((repository / '.git').exists())
                subprocess.run(['git', '-C', str(repository), 'cat-file', '-e', record['head'] + '^{commit}'], check=True, capture_output=True)

    def test_local_package_dependencies_resolve_to_the_declared_package(self):
        checked = 0
        for repository in WORKSPACE.glob('elinea-*'):
            manifest = repository / 'package.json'
            if not manifest.exists():
                continue
            package = json.loads(manifest.read_text())
            for group in ['dependencies', 'devDependencies', 'peerDependencies']:
                for name, version in package.get(group, {}).items():
                    if not version.startswith('file:'):
                        continue
                    target = repository / version.removeprefix('file:') / 'package.json'
                    with self.subTest(consumer=repository.name, dependency=name):
                        self.assertTrue(target.exists(), str(target))
                        self.assertEqual(json.loads(target.read_text())['name'], name)
                    checked += 1
        self.assertGreater(checked, 0)

    def test_npm_lock_root_identity_matches_application_manifest(self):
        for repository in WORKSPACE.glob('elinea-*'):
            lock_path = repository / 'package-lock.json'
            manifest_path = repository / 'package.json'
            if not lock_path.exists() or not manifest_path.exists():
                continue
            package = json.loads(manifest_path.read_text())
            lock = json.loads(lock_path.read_text())
            with self.subTest(repository=repository.name):
                self.assertEqual(lock['name'], package['name'])
                self.assertEqual(lock['packages']['']['name'], package['name'])

    def test_checkout_paths_and_legal_contract_fixture_exist(self):
        workflow = (DEPLOY / '.github/workflows/publish-images.yml').read_text()
        for repository in ['elinea-api', 'elinea-ecommerce-storefront', 'elinea-sdk', 'elinea-ui']:
            self.assertIn('path: workspace/' + repository, workflow)
            self.assertTrue((WORKSPACE / repository / '.git').exists())
        self.assertTrue((WORKSPACE / 'elinea-api/resources/legal/terms-1.1.md').exists())

    def test_release_checkouts_use_the_selected_environment_branch(self):
        workflow = (DEPLOY / '.github/workflows/publish-images.yml').read_text()
        checkouts = workflow.split('uses: actions/checkout@v4')[1:]
        self.assertEqual(len(checkouts), 8)
        for checkout in checkouts:
            self.assertIn("ref: ${{ inputs.environment == 'production' && 'master' || 'develop' }}", checkout.split('      - name:')[0])
        for environment, branch in [('production', 'master'), ('homologation', 'develop')]:
            result = subprocess.run(['bash', str(DEPLOY / 'scripts/deploy.sh'), '--' + environment, '--dry-run'], check=True, capture_output=True, text=True)
            self.assertIn('Branch: ' + branch, result.stdout)

    def test_existing_image_names_remain_compatible_with_compose(self):
        workflow = (DEPLOY / '.github/workflows/publish-images.yml').read_text()
        compose = (DEPLOY / 'compose.yml').read_text()
        for name in ['elinea-api', 'elinea-api-web', 'elinea-storefront']:
            self.assertIn('/' + name + ':', workflow)
            self.assertIn('/' + name + ':', compose)

    def test_deploy_scripts_are_valid_linux_shell(self):
        for path in (DEPLOY / 'scripts').glob('*.sh'):
            with self.subTest(script=path.name):
                self.assertNotIn(b'\r\n', path.read_bytes())
                subprocess.run(['bash', '-n', str(path)], check=True, capture_output=True)

    def test_deploy_runs_only_enabled_module_migrations(self):
        runner = DEPLOY / 'scripts/migrate-api.sh'
        with tempfile.TemporaryDirectory() as temporary:
            php = Path(temporary) / 'php'
            php.write_text('#!/bin/sh\nprintf "%s\\n" "$2"\n[ "$2" != "${FAILING_MIGRATION:-}" ]\n')
            php.chmod(0o755)
            base_env = {'PATH': temporary + os.pathsep + os.defpath}
            active_env = {
                'CORE_MODULE_ENABLED': 'true',
                'AI_MODULE_ENABLED': '1',
                'AI_ENCRYPTION_KEY': 'fixture',
                'BILLING_MODULE_ENABLED': 'true',
                'BILLING_DB_CONNECTION': 'pgsql',
                'BILLING_DB_HOST': 'postgres.test',
                'BILLING_DB_DATABASE': 'billing',
                'BILLING_DB_USERNAME': 'billing',
            }
            cases = [
                ({}, 0, ['migrate']),
                (active_env, 0, ['migrate', 'core:migrate', 'ai:migrate', 'billing:migrate']),
                ({**active_env, 'BILLING_DB_CONNECTION': 'mysql', 'BILLING_DB_HOST': '', 'BILLING_DB_DATABASE': '', 'BILLING_DB_USERNAME': ''}, 0, ['migrate', 'core:migrate', 'ai:migrate', 'billing:migrate']),
                ({**active_env, 'FAILING_MIGRATION': 'ai:migrate'}, 1, ['migrate', 'core:migrate', 'ai:migrate']),
                ({**active_env, 'AI_ENCRYPTION_KEY': ''}, 1, []),
                ({**active_env, 'BILLING_DB_HOST': ''}, 1, []),
                ({**active_env, 'BILLING_DB_CONNECTION': 'sqlite', 'BILLING_DB_DATABASE': ':memory:'}, 1, []),
            ]
            for env, exit_code, commands in cases:
                with self.subTest(env=env):
                    result = subprocess.run(['sh', str(runner)], env={**base_env, **env}, capture_output=True, text=True)
                    self.assertEqual(result.returncode, exit_code, result.stderr)
                    self.assertEqual(result.stdout.splitlines(), commands)


if __name__ == '__main__':
    unittest.main()
