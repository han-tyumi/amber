import * as $responseBody from "$/amber/amber/serve/response_body.mjs";
import type { FetchBody$ } from "$/gleam_fetch/gleam/fetch.mjs";
import * as $http from "$/gleam_http/gleam/http.mjs";
import * as $request from "$/gleam_http/gleam/http/request.mjs";
import * as $response from "$/gleam_http/gleam/http/response.mjs";
import { unwrap } from "$/gleam_stdlib/gleam/result.mjs";
import { fromBitArray } from "~/utils/bit_array.ts";
import { fromArray, toArray } from "~/utils/list.ts";
import { toOption } from "~/utils/option.ts";
import { fromBitArrayReadable } from "~/utils/stream.ts";

const switchingProtocolsStatus = 101;
const nullBodyStatuses = [204, 205, 304];
const decompressedEncodings = ["gzip", "br"];

function toMethod(method: string): $http.Method$ {
  return unwrap($http.parse_method(method), $http.Method$Other(method));
}

/**
 * Parses the URL of a request. Deno builds it from the `Host` header as sent,
 * so `localhost` stands in for a host that cannot be parsed.
 */
function toUrl(request: Request): URL {
  return URL.parse(request.url) ??
    new URL(request.url.replace(/(?<=^https?:\/\/)[^/?]*/, "localhost"));
}

/**
 * Converts a request, keeping the original as the body so that it can be read
 * or upgraded to a WebSocket.
 */
export function toRequest$(
  request: Request,
): $request.Request$<FetchBody$> {
  const url = toUrl(request);
  return $request.Request$Request(
    toMethod(request.method),
    fromArray([...request.headers]),
    request,
    url.protocol === "https:" ? $http.Scheme$Https() : $http.Scheme$Http(),
    url.hostname,
    toOption(url.port === "" ? null : Number(url.port)),
    url.pathname,
    toOption(url.search === "" ? null : url.search.slice(1)),
  );
}

function toFetched(
  body: $responseBody.ResponseBody$,
): Request | Response | undefined {
  return $responseBody.ResponseBody$isFetched(body)
    ? $responseBody.ResponseBody$Fetched$0(body)
    : undefined;
}

function toBodyInit(body: $responseBody.ResponseBody$): BodyInit | null {
  if ($responseBody.ResponseBody$isText(body)) {
    return $responseBody.ResponseBody$Text$0(body);
  }
  if ($responseBody.ResponseBody$isBytes(body)) {
    return fromBitArray($responseBody.ResponseBody$Bytes$0(body));
  }
  if ($responseBody.ResponseBody$isStream(body)) {
    return fromBitArrayReadable($responseBody.ResponseBody$Stream$0(body));
  }
  return toFetched(body)?.body ?? null;
}

/**
 * Whether the headers describe a compressed body that `fetch` has already
 * decompressed.
 */
function describesCompressedBody(
  headers: Headers,
  fetched: Request | Response | undefined,
): boolean {
  if (!(fetched instanceof Response) || fetched.type === "default") {
    return false;
  }
  const encoding = fetched.headers.get("content-encoding");
  return fetched.body !== null && encoding !== null &&
    decompressedEncodings.includes(encoding.toLowerCase()) &&
    headers.get("content-encoding") === encoding;
}

function toHeaders(
  response: $response.Response$<$responseBody.ResponseBody$>,
): Headers {
  const headers = new Headers();
  for (
    const [name, value] of toArray(
      $response.Response$Response$headers(response),
    )
  ) {
    headers.append(name, value);
  }

  const fetched = toFetched($response.Response$Response$body(response));
  if (describesCompressedBody(headers, fetched)) {
    headers.delete("content-encoding");
    headers.delete("content-length");
  }
  return headers;
}

/**
 * Builds the response to send. The response Deno created for a WebSocket
 * upgrade only completes the upgrade when the same object is sent back.
 *
 * @throws {RangeError} When the status is not one a server can send.
 * @throws {TypeError} When a header is invalid or the body was already read.
 */
export function fromResponse$(
  response: $response.Response$<$responseBody.ResponseBody$>,
): Response {
  const status = $response.Response$Response$status(response);
  const body = $response.Response$Response$body(response);

  const fetched = toFetched(body);
  if (
    fetched instanceof Response && fetched.status === switchingProtocolsStatus
  ) {
    return fetched;
  }

  return new Response(
    nullBodyStatuses.includes(status) ? null : toBodyInit(body),
    { status, headers: toHeaders(response) },
  );
}

/**
 * Converts the response of a WebSocket upgrade, keeping the original as the
 * body so that it can be sent back.
 */
export function toUpgradeResponse$(
  response: Response,
): $response.Response$<$responseBody.ResponseBody$> {
  return $response.Response$Response(
    response.status,
    fromArray([...response.headers]),
    $responseBody.ResponseBody$Fetched(response),
  );
}
