# Runs krr and puts its report on the web page's volume, with a date on top. If
# krr fails, the old page stays.
import datetime
import os
import subprocess
import sys

NEW = "/report/new.html"

subprocess.run(
    [sys.executable, "krr.py", "simple", "--formatter=html", "--fileoutput=/tmp/krr.html", *sys.argv[1:]],
    check=True,
)
with open("/tmp/krr.html", encoding="utf-8") as report:
    page = report.read()

made = datetime.datetime.now(datetime.timezone.utc).strftime("%d %B %Y, %H:%M UTC")
page = page.replace(
    "<style>",
    "<title>krr: what each app should ask for</title>\n<style>\n"
    "body { margin: 2rem; }\npre { font-size: 12px; line-height: 1.2; }\nh1, p { font-family: system-ui, sans-serif; }\n",
    1,
).replace(
    "<body>",
    f"<body>\n<h1>What each app should ask for</h1>\n<p>Made on {made}. In each cell: what it asks for now -&gt; krr's advice.</p>",
    1,
)
with open(NEW, "w", encoding="utf-8") as target:
    target.write(page)
os.replace(NEW, "/report/index.html")
