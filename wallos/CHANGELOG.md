# Wallos add-on

## 6.4.0

## [6.4.0](https://github.com/ellite/Wallos/compare/v6.3.4...v6.4.0) (2027-01-01)


### Features

* **api:** read and save the dashboard widget order ([b23a7b8](https://github.com/ellite/Wallos/commit/b23a7b82a4f0cb92d48a1981bfde14e124d58233))


### Bug Fixes

* **api:** let a Bearer header count only when the request has no key of its own ([a3d7739](https://github.com/ellite/Wallos/commit/a3d773982c722a11df6549cdd8fcb1a2344e7b44))
* **dashboard:** compact the widget editor's button and toggles and let it fill the page ([423d9e5](https://github.com/ellite/Wallos/commit/423d9e52513de3379b35f15d07ad09e7d0b9cdd3))
* **dashboard:** translate the widget editor and number its migration after the security fix ([965da52](https://github.com/ellite/Wallos/commit/965da52b801d2374b48e7970afd1ec93e15bf914))
* nothing is still due before a subscription's start date ([b285855](https://github.com/ellite/Wallos/commit/b2858553934ccf1e3a51b6ced9528e5aaee6f2de))


### Also in this release

* **Dashboard:** reorder and hide widgets ([#1389](https://github.com/ellite/Wallos/pull/1389)) by @uniskela
* **Notifications:** settings that rely on the instance's Telegram, ntfy, Gotify or Pushover configuration can be saved ([#1388](https://github.com/ellite/Wallos/pull/1388), fixes [#1374](https://github.com/ellite/Wallos/issues/1374)) by @Saksham576
* **API:** the API key can be sent in the `X-API-Key` or `Authorization: Bearer` header ([#1387](https://github.com/ellite/Wallos/pull/1387), closes [#1379](https://github.com/ellite/Wallos/issues/1379)) by @Saksham576
* **Costs:** payments before a subscription's start date are no longer counted ([#1390](https://github.com/ellite/Wallos/pull/1390)) by @rawsun007
* **Subscriptions:** new subscriptions use your local date ([#1392](https://github.com/ellite/Wallos/pull/1392)) by @HaseebUllahButt
* **Calendar:** the export link keeps working after changing the month ([#1395](https://github.com/ellite/Wallos/pull/1395)) by @HaseebUllahButt

### ⚠️ If you use Pushover on an instance with more than one account

Saving Pushover settings used to overwrite the Pushover settings of **every** account. This is fixed, but values already overwritten cannot be restored: each user should check their Pushover settings and enter their keys again.


[View on GitHub](https://github.com/ellite/Wallos/releases/tag/v6.4.0)
