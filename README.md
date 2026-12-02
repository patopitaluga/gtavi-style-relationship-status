# GTA VI-Style Relationship Status

A relationship-status page inspired by the look of GTA VI. It uses OpenAI's image generation service to create character artwork from your photos. Edit the two character names directly on the page.

![Example character image output](output-example.jpg)

Live: https://patopitaluga.github.io/gtavi-style-relationship-status/

## Index

- [Setup](#setup)
- [Generate the character image](#generate-the-character-image)

## Setup

To preview the page locally, open `index.html` in a browser, or start the local server:

```sh
node local-server.js
```

Then visit [http://localhost:3000](http://localhost:3000).

### Generate the character image

First, have two pictures of the two people. Each image should be smaller than 1024 pixels wide and 1024 pixels tall.

To create the images of the characters, put the two individual character reference images in the project directory:

- `character-1.jpg` — reference for the left character
- `character-2.jpg` — reference for the right character

These input images are excluded from Git. Add your own files with those names locally.

Create a `.env` file in the project directory and set your OpenAI API key:

```dotenv
OPENAI_API_KEY=your_api_key
```

Keep `.env` private; it is excluded from Git. Run the generator from the project directory:

```sh
chmod +x generate-characters.sh
./generate-characters.sh
```

The script writes `characters.png` in the project directory. Image generation uses the OpenAI Images API and may incur API charges.
