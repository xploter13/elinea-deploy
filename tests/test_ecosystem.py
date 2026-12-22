"""Cross-repository contracts; run in a checkout containing the sibling repositories."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import textwrap
import unittest


WORKSPACE = Path(os.environ.get('ELINEA_WORKSPACE', Path(__file__).resolve().parents[2]))
DEPLOY = Path(__file__).resolve().parents[1]
RENAMES = {
    'elinea-admin': 'elinea-ecommerce-admin',
    'elinea-storefront': 'elinea-ecommerce-storefront',
}


class EcosystemContracts(unittest.TestCase):
    @unittest.skipUnless(shutil.which('docker'), 'Docker Compose required')
    def test_storefront_uses_api_alias_exclusive_to_its_backend(self):
        for env in ['homologation', 'production']:
            example = '.env.example' if env == 'production' else '.env.homologation.example'
            config = json.loads(subprocess.check_output([
                'docker', 'compose', '--env-file', example, '-p', 'elinea-' + env,
                '-f', 'compose.yml', '-f', f'compose.{env}.yml', 'config', '--format', 'json',
            ], cwd=DEPLOY))
            api = config['services']['api-web']['networks']
            store = config['services']['storefront']
            self.assertIn('backend', store['networks'])
            self.assertEqual(config['networks']['backend']['name'], f'elinea-{env}_backend')
            self.assertIn('elinea-api-backend', api['backend']['aliases'])
            self.assertNotIn('elinea-api-backend', (api['proxy'] or {}).get('aliases', []))
            self.assertEqual(store['environment']['NUXT_API_BASE'], 'http://elinea-api-backend/api/v1')

    @unittest.skipUnless(shutil.which('docker'), 'Docker Compose required')
    def test_production_data_prefix_isolates_data_but_keeps_certificates(self):
        def volumes(environment, prefix):
            project = 'elinea-' + environment
            example = '.env.example' if environment == 'production' else '.env.homologation.example'
            config = subprocess.check_output([
                'docker', 'compose', '--env-file', example, '-p', project,
                '-f', 'compose.yml', '-f', f'compose.{environment}.yml', 'config', '--format', 'json',
            ], cwd=DEPLOY, env={**os.environ, 'PRODUCTION_DATA_PREFIX': prefix})
            return {k: v['name'] for k, v in json.loads(config)['volumes'].items()}

        original = volumes('production', '')
        fresh = volumes('production', 'elinea-prod-new')
        staging = volumes('homologation', 'elinea-prod-new')
        for key in ['mysql_data', 'redis_data', 'api_storage']:
            self.assertEqual(original[key], 'elinea-production_' + key)
            self.assertEqual(fresh[key], 'elinea-prod-new_' + key)
            self.assertEqual(staging[key], 'elinea-homologation_' + key)
        self.assertEqual(fresh['traefik_certs'], 'elinea-production_traefik_certs')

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
            self.assertIn(f'serviço hub em elinea-{environment}', result.stdout)

    def test_deploys_hub_in_both_environments_with_ai_disabled(self):
        with tempfile.TemporaryDirectory() as temporary:
            workspace = Path(temporary)
            deploy = workspace / 'elinea-deploy'
            shutil.copytree(DEPLOY / 'scripts', deploy / 'scripts')
            shutil.copy(DEPLOY / 'root.dockerignore', deploy)
            env_file = deploy / '.env.homologation'
            env_file.write_text(
                'DOMAIN=homolog.example.test\nREGISTRY_NAMESPACE=fixture\n'
                'HUB_HOST=portal.homolog.example.test\n'
                'CORE_MODULE_ENABLED=false\nCORE_SINGLE_SIGN_ON_ENABLED=true\n'
                'CORS_ALLOWED_ORIGINS=https://homolog.example.test\nAI_MODULE_ENABLED=false\n'
                'NUXT_PUBLIC_AI_URL=https://ai.homolog.example.test\n'
                'NUXT_PUBLIC_BILLING_API_BASE=https://api.homolog.example.test/api/v1/billing\n'
            )
            for repository in [
                'elinea-api', 'elinea-admin', 'elinea-gestao', 'storefront-origin',
                'elinea-sdk', 'elinea-ui', 'elinea-site', 'elinea-hub-spa',
            ]:
                checkout = workspace / repository
                subprocess.run(['git', 'init', '-q', '-b', 'develop', str(checkout)], check=True)
                subprocess.run([
                    'git', '-C', str(checkout), '-c', 'user.name=Fixture', '-c', 'user.email=fixture@example.test',
                    'commit', '-qm', 'Initial commit', '--allow-empty',
                ], check=True)
                subprocess.run(['git', '-C', str(checkout), 'remote', 'add', 'origin', '.'], check=True)

            docker = workspace / 'docker'
            docker.write_text(textwrap.dedent('''\
                #!/usr/bin/env python3
                import json
                import os
                from pathlib import Path
                import sys

                args = sys.argv[1:]
                keys = ['HUB_HOST', 'CORE_MODULE_ENABLED', 'CORE_HUB_URL', 'CORS_ALLOWED_ORIGINS']
                with Path(os.environ['DOCKER_CALLS']).open('a') as log:
                    log.write(json.dumps([args, {key: os.environ.get(key) for key in keys}]) + '\\n')
                if args[-2:] == ['config', '--environment']:
                    print(Path(args[args.index('--env-file') + 1]).read_text())
                elif 'SHOW TABLES' in args[-1]:
                    print('core_users')
                elif 'mysqldump' in args[-1] and not os.environ.get('EMPTY_BACKUP'):
                    print('-- Dump fixture')
                elif 'horizon:list' in args:
                    print('| supervisor-fixture | running |')
                elif args[-1].endswith('/precos?periodo=monthly'):
                    if os.environ.get('SITE_REDIRECT_MISSING'):
                        print('  HTTP/1.1 200 OK')
                    else:
                        print('  HTTP/1.1 301 Moved Permanently')
                        print('  Location: /e-commerce/precos?periodo=monthly')
            '''))
            docker.chmod(0o755)
            log = workspace / 'docker-calls.jsonl'
            command = [
                'bash', str(deploy / 'scripts/deploy.sh'), '--homologation',
                '--source-root', str(workspace),
            ]
            env = {
                'PATH': str(workspace) + os.pathsep + os.environ['PATH'],
                'DOCKER_CALLS': str(log),
                'GIT_CONFIG_COUNT': '1',
                'GIT_CONFIG_KEY_0': f'url.{workspace / "storefront-origin"}.insteadOf',
                'GIT_CONFIG_VALUE_0': 'git@github.com:xploter13/elinea-ecommerce-storefront.git',
            }
            subprocess.run(command + ['--version', 'test'], env=env, capture_output=True, text=True, check=True)
            calls = [json.loads(line) for line in log.read_text().splitlines()]
            hub_build, _ = next((args, values) for args, values in calls if 'APP_DIR=elinea-hub-spa' in args)
            self.assertIn('fixture/elinea-hub-spa:homologation-test', hub_build)
            self.assertIn('NUXT_PUBLIC_CORE_API_BASE=https://api.homolog.example.test/api/v1/core', hub_build)
            self.assertIn('NUXT_PUBLIC_CORE_SIGN_ON_ENABLED=true', hub_build)
            self.assertIn('NUXT_PUBLIC_AI_URL=', hub_build)
            site_build, _ = next((args, values) for args, values in calls if 'APP_DIR=elinea-site' in args)
            self.assertIn('NUXT_PUBLIC_HUB_URL=https://portal.homolog.example.test', site_build)
            self.assertIn('NUXT_PUBLIC_BILLING_API_BASE=', site_build)
            self.assertIn(f'nginx_config={deploy / "docker/nginx"}', site_build)
            admin_build, _ = next((args, values) for args, values in calls if 'APP_DIR=elinea-admin' in args)
            self.assertIn('NUXT_PUBLIC_CORE_SIGN_ON_HUB_ORIGIN=https://portal.homolog.example.test', admin_build)
            self.assertIn('fixture/elinea-admin:homologation-test', admin_build)
            self.assertFalse((workspace / 'elinea-ecommerce-admin').exists())
            self.assertTrue((workspace / 'elinea-ecommerce-storefront' / '.git').is_dir())
            self.assertTrue(any('APP_DIR=elinea-ecommerce-storefront' in args for args, _ in calls))
            migration = next(values for args, values in calls if args[-4:] == ['-T', 'api', 'sh', '-se'])
            self.assertEqual(migration['CORE_MODULE_ENABLED'], 'true')
            self.assertEqual(migration['CORE_HUB_URL'], 'https://portal.homolog.example.test')
            self.assertEqual(migration['CORS_ALLOWED_ORIGINS'], 'https://homolog.example.test,https://portal.homolog.example.test')
            self.assertTrue(any(args[-1].endswith('/api/v1/core/health') for args, _ in calls))
            hub_check, values = next(
                (args, values) for args, values in calls
                if args[-5:] == ['hub', 'wget', '-qO', '/dev/null', 'http://127.0.0.1/index.html']
            )
            self.assertIn('elinea-homologation', hub_check)
            self.assertIn(str(deploy / 'compose.hub.yml'), hub_check)
            self.assertEqual(values['HUB_HOST'], 'portal.homolog.example.test')
            self.assertNotIn('elinea-ai-spa', log.read_text())
            self.assertNotIn('/api/v1/ai/', log.read_text())
            self.assertIn('IMAGE_TAG=homologation-test', env_file.read_text())

            failed = subprocess.run(
                command + ['--skip-update', '--version', 'no-redirect'],
                env={**env, 'SITE_REDIRECT_MISSING': '1'}, capture_output=True, text=True,
            )
            self.assertNotEqual(failed.returncode, 0)
            self.assertIn('HTTP 301 e preservar a query', failed.stderr)
            self.assertIn('IMAGE_TAG=homologation-test', env_file.read_text())

            log.unlink()
            subprocess.run(command + ['--stop'], env=env, capture_output=True, text=True, check=True)
            calls = [json.loads(line) for line in log.read_text().splitlines()]
            self.assertEqual(
                [args[args.index('-p') + 1] for args, _ in calls if 'down' in args],
                ['elinea-hub-homologation', 'elinea-homologation'],
            )

            # Exercise the same release with production branches and isolated settings.
            log.unlink()
            for git_dir in workspace.glob('*/.git'):
                subprocess.run(['git', '-C', str(git_dir.parent), 'switch', '-qc', 'master'], check=True)
            prod = deploy / '.env.production'
            prod.write_text(
                'DOMAIN=elinea.com.br\nAPP_ENV=production\nENVIRONMENT_SLUG=production\n'
                'REGISTRY_NAMESPACE=fixture\nHUB_ENABLED=true\nCORE_MODULE_ENABLED=true\n'
                'APP_KEY=test\nDB_DATABASE=test\nDB_USERNAME=test\nDB_PASSWORD=test\n'
                'MYSQL_ROOT_PASSWORD=test\nREDIS_PASSWORD=test\nCF_DNS_API_TOKEN=test\nACME_EMAIL=test\n'
            )
            release = command[:2] + ['--production', '--yes', '--skip-update', '--version', 'test'] + command[3:]
            empty = subprocess.run(release, env={**env, 'EMPTY_BACKUP': '1'}, capture_output=True, text=True)
            self.assertIn('backup do banco ficou vazio', empty.stderr)
            self.assertNotIn('IMAGE_TAG=', prod.read_text())
            self.assertNotIn('"run", "--rm"', log.read_text())
            log.unlink()
            result = subprocess.run(release, env=env, capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn('IMAGE_TAG=production-test', prod.read_text())
            calls = [json.loads(line) for line in log.read_text().splitlines()]
            stop = next(i for i, (args, _) in enumerate(calls) if 'stop' in args)
            dump = next(i for i, (args, _) in enumerate(calls) if 'mysqldump' in args[-1])
            migration = next(i for i, (args, _) in enumerate(calls) if 'run' in args)
            self.assertLess(stop, dump)
            self.assertLess(dump, migration)
            self.assertTrue(any(args[-3:] == ['--wait', 'mysql', 'redis'] for args, _ in calls))
            self.assertIn('NUXT_PUBLIC_ECOMMERCE_ADMIN_URL=https://admin.elinea.com.br', log.read_text())
            self.assertIn('NUXT_PUBLIC_CORE_API_BASE=https://api.elinea.com.br/api/v1/core', log.read_text())
            self.assertIn('fixture/elinea-hub-spa:production-test', log.read_text())
            self.assertNotIn('homolog.', log.read_text())
            self.assertNotIn('elinea-ai-spa', log.read_text())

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
