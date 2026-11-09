# Checkpoint 4 — Finance Tracking

Scope: the four Checkpoint 4 requirements in [CS408 Project Specification.pdf](CS408%20Project%20Specification.pdf).

| Requirement | Implementation |
| --- | --- |
| Financial accounts with create/edit/delete | [FinancialAccount](../app/models/financial_account.rb), [controller](../app/controllers/financial_accounts_controller.rb), and [views](../app/views/financial_accounts). Name, account type, and opening balance; account details show current balance and recent transactions. |
| Transaction model and categories with the same functionality | [FinancialTransaction](../app/models/financial_transaction.rb) uses the specification's `transactions` table. Transactions support create, view, edit, and delete with account, optional category, description, positive amount, income/expense type, and date. [TransactionCategory](../app/models/transaction_category.rb) has create/edit/delete forms separate from note categories. |
| Finance dashboard and account balance calculations | [/finances](../app/views/finances/show.html.erb) shows total balance, current-month income, expenses and net, individual accounts, and recent transactions. Header and workspace dashboard link to Finances. |
| Transaction filtering by category or date | [/transactions](../app/views/financial_transactions/index.html.erb) combines category, account, and inclusive start/end date filters. Either date boundary can be omitted. Results sort newest date first, 20 per page; pagination preserves filters. Invalid dates or reversed ranges display an error. Clear resets filters. |

## Balance and deletion behavior

All amounts use **USD** with at most two decimal places and PostgreSQL fixed-precision decimal storage. Transactions require positive amounts; income adds and expenses subtract. Negative opening balances represent existing debt. Transfers and currency conversion are outside this checkpoint.

The database stores an editable `opening_balance`; `FinancialAccount#current_balance` calculates opening balance + income − expenses from saved transactions. It is deliberately derived instead of stored, so transaction creation, editing, type changes, moving to another account, and deletion cannot leave a cached balance stale. Opening balances are not counted as income.

Balances include all saved transactions, including future dates. Monthly dashboard totals use transaction dates in the current calendar month. Dashboard totals cover the signed-in user's complete finance data and are independent of history filters.

Deleting a category preserves transactions and clears their category. Deleting an account permanently deletes its transactions; the account page explains this in an expandable deletion section before the delete button. Deleting a user removes their finance records.

Every finance route requires login. Reads and writes use the current user's associations, including filter IDs and account preselection. Model validation rejects foreign or nonexistent account/category assignments. Strong parameters exclude owner IDs. Text renders escaped, and financial amounts and account types are filtered from parameter logs. Foreign keys, required columns, positive-amount and transaction-type checks protect database integrity.

## Existing installation

The [additive migration](../db/migrate/20261108000000_create_finance_tracking.rb) creates `financial_accounts`, `transaction_categories`, and `transactions`. No new gems or frontend build are needed.

With your usual database environment configured:

```bash
bundle install
bundle exec rails db:prepare
RAILS_ENV=test bundle exec rails db:prepare
bundle exec rails test
bundle exec rails zeitwerk:check
```

Restart the application after preparing the database. The existing `start.sh` and `deploy/deploy.sh` already call `db:prepare`. When updating EC2, back up the production database/source, deploy the updated repository, run database preparation with the production environment loaded, and restart Nexus using the existing deployment procedure. No live deployment was performed during this implementation.

## Validation

Verified locally on Windows with Ruby 4.0.6, Rails 7.2, and PostgreSQL 16.4:

- Full Rails suite: **54 tests, 634 assertions, 0 failures, 0 errors, 0 skips**.
- [Finance model tests](../test/models/finance_test.rb): decimal validation, required values, ownership, per-user name uniqueness, balance arithmetic after edits/moves/deletion, and dependent deletion.
- [Finance integration tests](../test/integration/finances_test.rb): account/category/transaction workflows, invalid drafts, authentication for every action, owner-only records and filters, forged assignments, HTML escaping, monthly dashboard totals, inclusive date/category filtering, and pagination.
- Migration smoke test in a separate temporary database: upgrade from Checkpoint 3 preserved an existing account, note, and workout; rollback and reapplication succeeded. The temporary database was removed afterward.
- Rails eager loading (`zeitwerk:check`): passed.
- Ruby and Rails ERB syntax: passed.
- Bash syntax for the three existing setup/deployment scripts: passed.
- `git diff --check`: passed.

GitHub Actions is already configured to run the full suite against PostgreSQL 16. Remote CI, interactive browser testing, and live EC2 deployment were not run here.

## Browser smoke test

1. Log in, choose **Finances**, and create an account with a $100 opening balance.
2. Create a **Food** transaction category.
3. Record a $10.25 expense. Check that the account and finance dashboard show $89.75.
4. Edit it into a $20 income. Check that the balance becomes $120.
5. Create another account; move the transaction to it and verify both account balances.
6. Filter transactions by account, category, and inclusive date range; clear filters.
7. Delete the category and verify that the transaction remains uncategorized with the same balance effect.
8. Delete the transaction and verify that its effect is removed. Check the account deletion explanation before deleting an account.
9. Log in as a second user and confirm that the first user's finance records are absent.

Finance charts and widgets on the central workspace dashboard belong to Checkpoint 5.
