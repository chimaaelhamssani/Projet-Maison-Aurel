INSERT INTO images_used(image_id, source_url, section) VALUES ('dMWEdVQcBW0', 'https://unsplash.com/photos/green-and-white-plant-in-close-up-photography-dMWEdVQcBW0', 'Experiences') ON CONFLICT (image_id) DO NOTHING;
INSERT INTO images_used(image_id, source_url, section) VALUES ('UO02gAW3c0c', 'https://unsplash.com/photos/gray-landmark-building-UO02gAW3c0c', 'Guide Marais') ON CONFLICT (image_id) DO NOTHING;
INSERT INTO images_used(image_id, source_url, section) VALUES ('CKn6fbGPOpE', 'https://unsplash.com/photos/people-walking-on-street-near-buildings-during-daytime-CKn6fbGPOpE', 'Guide Montmartre') ON CONFLICT (image_id) DO NOTHING;
INSERT INTO images_used(image_id, source_url, section) VALUES ('p5IyIl4wIfU', 'https://unsplash.com/photos/black-and-white-restaurant-with-chairs-and-tables-p5IyIl4wIfU', 'Guide Saint-Germain') ON CONFLICT (image_id) DO NOTHING;
INSERT INTO images_used(image_id, source_url, section) VALUES ('F72OPQwVITo', 'https://unsplash.com/photos/a-man-sitting-in-a-chair-in-front-of-a-store-F72OPQwVITo', 'Guide Quais de Seine') ON CONFLICT (image_id) DO NOTHING;
SELECT * FROM images_used ORDER BY id;
