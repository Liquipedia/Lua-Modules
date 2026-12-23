import contextlib
import functools
import http.cookiejar
import os
import pathlib
import time

import requests

from typing import Any, Optional

from deploy_util import (
    HEADER,
    SLEEP_DURATION,
    write_to_github_summary_file,
)

__all__ = [
    "MediaWikiSession",
    "MediaWikiSessionError",
]

ACTIONS_STEP_DEBUG = os.getenv("ACTIONS_STEP_DEBUG") == "true"
GITHUB_ACTIONS = os.getenv("GITHUB_ACTIONS") == "true"
DEPLOY_TRIGGER = os.getenv("DEPLOY_TRIGGER")
DRY_RUN = bool(int(os.getenv("DRY_RUN", 0)))
WIKI_BASE_URL = os.getenv("WIKI_BASE_URL")
WIKI_USER = os.getenv("WIKI_USER")
WIKI_PASSWORD = os.getenv("WIKI_PASSWORD")

REDACTED = "***"
SECRET_FIELDS = frozenset({"lgpassword", "lgtoken", "token"})
_secrets: set[str] = set()


def _register_secret(value: Optional[str]) -> None:
    if not value or value in _secrets:
        return
    _secrets.add(value)
    if GITHUB_ACTIONS:
        # Elsewhere this would print the raw value
        print(f"::add-mask::{value}")


def _scrub(text: str) -> str:
    for secret in _secrets:
        text = text.replace(secret, REDACTED)
    return text


def _redact(value: Any) -> str:
    if isinstance(value, dict):
        value = {
            key: REDACTED if key in SECRET_FIELDS and item else item
            for key, item in value.items()
        }
    return _scrub(str(value))


_register_secret(WIKI_PASSWORD)


class MediaWikiSessionError(IOError):
    pass


class MediaWikiSession(contextlib.AbstractContextManager):
    __cookie_jar: http.cookiejar.FileCookieJar
    __session: requests.Session
    __wiki: str

    def __init__(self, wiki: str):
        self.__wiki = wiki
        self.__cookie_jar = self.__read_cookie_jar()
        self.__session = requests.session()
        self.__session.cookies = self.__cookie_jar
        self.__session.headers.update(HEADER)

    def __read_cookie_jar(self) -> http.cookiejar.FileCookieJar:
        pathlib.Path("cookies").mkdir(exist_ok=True)
        ckf = f"cookies/cookie_{self.wiki}.ck"
        cookie_jar = http.cookiejar.LWPCookieJar(filename=ckf)
        with contextlib.suppress(OSError):
            cookie_jar.load(ignore_discard=True)
        return cookie_jar

    @functools.cache
    def __get_wiki_api_url(self):
        return f"{WIKI_BASE_URL}/{self.wiki}/api.php"

    def _login(self):
        token_response = self.make_action(
            "query", params={"meta": "tokens", "type": "login"}
        )
        login_token = token_response["tokens"]["logintoken"]
        _register_secret(login_token)
        self.make_action(
            "login",
            data={
                "lgname": WIKI_USER,
                "lgpassword": WIKI_PASSWORD,
                "lgtoken": login_token,
            },
        )
        self.__cookie_jar.save(ignore_discard=True)
        self.cooldown()

    @functools.cached_property
    def token(self) -> str:
        if DRY_RUN:
            return "DRY_RUN_DUMMY_TOKEN"
        self._login()
        token = self.make_action("query", params={"meta": "tokens"})["tokens"][
            "csrftoken"
        ]
        _register_secret(token)
        return token

    @property
    def wiki(self) -> str:
        return self.__wiki

    def make_action(
        self, action: str, params: Optional[dict] = None, data: Optional[dict] = None
    ) -> dict[str, Any]:
        merged_params = {"format": "json", "action": action}
        if params is not None:
            merged_params |= params
        if DRY_RUN:
            print(f"HEADER: {HEADER}")
            print(f"PARAM: {_redact(merged_params)}")
            print(f"DATA: {_redact(data)}")
            return True, False
        response = self.__session.post(
            self.__get_wiki_api_url(), params=merged_params, data=data
        )
        if ACTIONS_STEP_DEBUG:
            print(f"params: {_redact(merged_params)}")
            print(f"data: {_redact(data)}")
            print(f"HTTP Status: {response.status_code}")
            print(f'Raw response: "{response}"')
        try:
            parsed_response: dict[str, Any] = response.json()
            if "error" in parsed_response.keys():
                raise MediaWikiSessionError(
                    _scrub(str(parsed_response["error"]["info"]))
                )
            return parsed_response[action]
        except requests.JSONDecodeError:
            raise MediaWikiSessionError(
                _scrub(f"{response.status_code} ({response.reason}): {response.text}")
            )

    def cooldown(self):
        time.sleep(SLEEP_DURATION)

    def deploy_file(
        self,
        file_path: pathlib.Path,
        file_content: str,
        target_page: str,
        deploy_reason: str,
    ) -> tuple[bool, bool]:
        payload = {
            "title": target_page,
            "text": file_content,
            "summary": f"Git: {deploy_reason}",
            "bot": "true",
            "recreate": "true",
            "token": self.token,
        }
        if DRY_RUN:
            print(f"HEADER: {HEADER}")
            print(f"PARAM: { {'format': 'json', 'action': 'edit'} }")
            print(f"DATA: {_redact(payload)}")
            return True, False
        try:
            change_made = False
            deployed = True
            response = self.make_action(
                "edit",
                data=payload,
            )
            result = response.get("result")
            new_rev_id = response.get("newrevid")
            if result == "Success":
                if new_rev_id is not None:
                    change_made = True
                    if DEPLOY_TRIGGER != "push":
                        print(f"::warning file={str(file_path)}::File changed")
                print(f"...{result}")
                print("...done")
                write_to_github_summary_file(
                    f":information_source: {str(file_path)} successfully deployed"
                )

            else:
                print(f"::warning file={str(file_path)}::failed to deploy")
                write_to_github_summary_file(
                    f":warning: {str(file_path)} failed to deploy"
                )
                deployed = False
            return deployed, change_made
        except MediaWikiSessionError as e:
            print(f"::warning file={str(file_path)}::failed to deploy (API error)")
            write_to_github_summary_file(
                f":warning: {str(file_path)} failed to deploy due to API error: {_scrub(str(e))}"
            )
            deployed = False
            return deployed, change_made
        finally:
            self.cooldown()

    def close(self):
        self.__cookie_jar.save(ignore_discard=True)
        self.__session.close()

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_value, traceback):
        self.close()
