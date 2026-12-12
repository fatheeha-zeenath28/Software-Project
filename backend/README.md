<p align="center">
  <a href="http://nestjs.com/" target="blank"><img src="https://nestjs.com/img/logo-small.svg" width="120" alt="Nest Logo" /></a>
</p>

[circleci-image]: https://img.shields.io/circleci/build/github/nestjs/nest/master?token=abc123def456
[circleci-url]: https://circleci.com/gh/nestjs/nest

  <p align="center">A progressive <a href="http://nodejs.org" target="_blank">Node.js</a> framework for building efficient and scalable server-side applications.</p>
    <p align="center">
<a href="https://www.npmjs.com/~nestjscore" target="_blank"><img src="https://img.shields.io/npm/v/@nestjs/core.svg" alt="NPM Version" /></a>
<a href="https://www.npmjs.com/~nestjscore" target="_blank"><img src="https://img.shields.io/npm/l/@nestjs/core.svg" alt="Package License" /></a>
<a href="https://www.npmjs.com/~nestjscore" target="_blank"><img src="https://img.shields.io/npm/dm/@nestjs/common.svg" alt="NPM Downloads" /></a>
<a href="https://circleci.com/gh/nestjs/nest" target="_blank"><img src="https://img.shields.io/circleci/build/github/nestjs/nest/master" alt="CircleCI" /></a>
<a href="https://coveralls.io/github/nestjs/nest?branch=master" target="_blank"><img src="https://coveralls.io/repos/github/nestjs/nest/badge.svg?branch=master#9" alt="Coverage" /></a>
<a href="https://discord.gg/G7Qnnhy" target="_blank"><img src="https://img.shields.io/badge/discord-online-brightgreen.svg" alt="Discord"/></a>
<a href="https://opencollective.com/nest#backer" target="_blank"><img src="https://opencollective.com/nest/backers/badge.svg" alt="Backers on Open Collective" /></a>
<a href="https://opencollective.com/nest#sponsor" target="_blank"><img src="https://opencollective.com/nest/sponsors/badge.svg" alt="Sponsors on Open Collective" /></a>
  <a href="https://paypal.me/kamilmysliwiec" target="_blank"><img src="https://img.shields.io/badge/Donate-PayPal-ff3f59.svg" alt="Donate us"/></a>
    <a href="https://opencollective.com/nest#sponsor"  target="_blank"><img src="https://img.shields.io/badge/Support%20us-Open%20Collective-41B883.svg" alt="Support us"></a>
  <a href="https://twitter.com/nestframework" target="_blank"><img src="https://img.shields.io/twitter/follow/nestframework.svg?style=social&label=Follow" alt="Follow us on Twitter"></a>
</p>
  <!--[![Backers on Open Collective](https://opencollective.com/nest/backers/badge.svg)](https://opencollective.com/nest#backer)
  [![Sponsors on Open Collective](https://opencollective.com/nest/sponsors/badge.svg)](https://opencollective.com/nest#sponsor)-->

## Description

[Nest](https://github.com/nestjs/nest) framework TypeScript starter repository.

## Project setup

```bash
$ npm install
```

## Compile and run the project

```bash
# development
$ npm run start

# watch mode
$ npm run start:dev

# production mode
$ npm run start:prod
```

## Run tests

```bash
# unit tests
$ npm run test

# e2e tests
$ npm run test:e2e

# test coverage
$ npm run test:cov
```

## Deployment

When you're ready to deploy your NestJS application to production, there are some key steps you can take to ensure it runs as efficiently as possible. Check out the [deployment documentation](https://docs.nestjs.com/deployment) for more information.

If you are looking for a cloud-based platform to deploy your NestJS application, check out [Mau](https://mau.nestjs.com), our official platform for deploying NestJS applications on AWS. Mau makes deployment straightforward and fast, requiring just a few simple steps:

```bash
$ npm install -g mau
$ mau deploy
```

With Mau, you can deploy your application in just a few clicks, allowing you to focus on building features rather than managing infrastructure.

## Resources

Check out a few resources that may come in handy when working with NestJS:

- Visit the [NestJS Documentation](https://docs.nestjs.com) to learn more about the framework.
- For questions and support, please visit our [Discord channel](https://discord.gg/G7Qnnhy).
- To dive deeper and get more hands-on experience, check out our official video [courses](https://courses.nestjs.com/).
- Deploy your application to AWS with the help of [NestJS Mau](https://mau.nestjs.com) in just a few clicks.
- Visualize your application graph and interact with the NestJS application in real-time using [NestJS Devtools](https://devtools.nestjs.com).
- Need help with your project (part-time to full-time)? Check out our official [enterprise support](https://enterprise.nestjs.com).
- To stay in the loop and get updates, follow us on [X](https://x.com/nestframework) and [LinkedIn](https://linkedin.com/company/nestjs).
- Looking for a job, or have a job to offer? Check out our official [Jobs board](https://jobs.nestjs.com).

## Support

Nest is an MIT-licensed open source project. It can grow thanks to the sponsors and support by the amazing backers. If you'd like to join them, please [read more here](https://docs.nestjs.com/support).

## Stay in touch

- Author - [Kamil Myśliwiec](https://twitter.com/kammysliwiec)
- Website - [https://nestjs.com](https://nestjs.com/)
- Twitter - [@nestframework](https://twitter.com/nestframework)

## License

Nest is [MIT licensed](https://github.com/nestjs/nest/blob/master/LICENSE).

## Sprint 2 backend APIs

The seed creates these stable demo users for the mock `x-user-id` header:

| Role    |  ID | Email             |
| ------- | --: | ----------------- |
| Admin   |   1 | admin@alict.com   |
| Teacher |   2 | teacher@alict.com |
| Student |   3 | student@alict.com |

The seed also creates the ICT subject, a course, class, Information Systems topic, and sample lesson. IDs 1–3 are reserved for these demo users; use a fresh development database before running the seed if those IDs are already occupied by unrelated users.

Apply the Sprint 2 migration with `npx prisma migrate dev` from this directory, then regenerate the client with `npx prisma generate`. Configure the R2 variables from `.env.example` before using upload or stream URL routes. Keep the R2 bucket private. The admin or teacher requests `POST /api/uploads/presign`, uploads the file directly to the returned short-lived PUT URL with the returned `Content-Type`, then submits the returned key when creating video metadata. The backend checks object size and MIME type again before saving metadata.

Video playback progress is sent to `POST /api/videos/:id/progress`: send `START` first and reuse the returned `sessionId` for `HEARTBEAT`, `PAUSE`, and `END`. Each event credits at most 20 seconds, events less than five seconds apart receive no credit, and completion uses `VIDEO_COMPLETION_THRESHOLD` (90% by default). `GET /api/videos/:id/progress/me` returns saved progress; `GET /api/learning/continue` and `/api/learning/summary` provide student home-screen data.

Tracked resource access is available through `POST /api/activity/resources/:id/download` and `POST /api/activity/past-papers/:id/view`. Both return a short-lived private R2 URL and write the corresponding learning activity; student access is limited to published records.

## Local database, environment, and tests

Install PostgreSQL and create a development database matching `DATABASE_URL` in `.env.example`, then run these commands from `backend/`:

```powershell
npm ci
Copy-Item .env.example .env
npx prisma format
npx prisma validate
npx prisma migrate dev
npx prisma db seed
npm run start:dev
```

The API requires `DATABASE_URL`. `PORT` and `CORS_ORIGINS` have local defaults. R2 requests require `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, and `R2_SECRET_ACCESS_KEY`; `R2_BUCKET` defaults to `alict-media`. `UPLOAD_URL_TTL_SECONDS` and `DOWNLOAD_URL_TTL_SECONDS` default to 900 and 3600 seconds. `VIDEO_COMPLETION_THRESHOLD` defaults to `0.9`. Copy real credentials only into the ignored local `.env`; never put them in `.env.example` or source control. Root `.gitignore` excludes `.env` files and allows `.env.example`.

Run backend tests from `backend/`:

```powershell
npm test -- --runInBand
npm run test:e2e -- --runInBand
```

The lesson E2E suite uses the real Prisma provider and creates temporary users and lesson data. Run it against a reachable PostgreSQL database with the migration applied. The seed is optional; the tests use unique subject codes. To check migration state, run `npx prisma migrate status` with the same `DATABASE_URL`.

## Cloudflare R2 manual verification

Before testing storage, confirm these settings in Cloudflare:

1. The bucket is named `alict-media` and public access is disabled.
2. Bucket CORS allows origin `http://localhost:5173`, methods `GET`, `PUT`, and `HEAD`, request header `Content-Type`, exposes `ETag`, and uses `MaxAgeSeconds: 3600`.
3. The API token has Object Read & Write permission scoped only to `alict-media`.
4. Local `.env` contains the matching account ID, access key ID, and secret access key.
5. As a teacher, call `POST /api/uploads/presign` with a small allowed file. Upload the file using `PUT` to the returned URL and the returned `Content-Type`; confirm it appears under its generated folder in the private bucket.
6. Save the returned key through the corresponding metadata endpoint, request its signed download/stream URL, and confirm the URL works before expiry. Delete the video and confirm its object is removed from R2.

Do not commit the token or any `.env` file. The automated storage tests validate signing and object-rule behavior with mocked object-store responses; a live bucket check requires the real account and credentials.
